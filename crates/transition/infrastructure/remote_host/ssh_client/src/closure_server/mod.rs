use std::collections::BTreeSet;
use std::fs;
use std::io;
use std::io::BufRead as _;
use std::io::BufReader;
use std::io::ErrorKind;
use std::io::Write;
use std::os::unix::net::UnixListener;
use std::os::unix::net::UnixStream;
use std::path::PathBuf;
use std::process::Command;
use std::process::Stdio;
use std::sync::Arc;
use std::sync::atomic::AtomicBool;
use std::sync::atomic::Ordering;
use std::thread;
use std::thread::JoinHandle;
use std::time::Duration;
use std::time::Instant;

pub(crate) mod serving;

use crate::Error;
use crate::error::parts::ErrorParts;
use serving::ClosureServing;

const ACCEPTANCE_PAUSE: Duration = Duration::from_millis(100);
const PROGRESS_INTERVAL: Duration = Duration::from_secs(10);
const TENTH_GIGABYTE: u64 = 100_000_000;
const MEGABYTE: u64 = 1_000_000;
const STORE_PATHS_FILE_NAME: &str = "store-paths";

pub(crate) struct ClosureServer {
    socket: PathBuf,
    stop: Arc<AtomicBool>,
    handle: JoinHandle<Result<(), Error>>,
}

fn server_error(path: &str, description: &impl ToString) -> Error {
    Error::from(ErrorParts {
        path: path.to_owned(),
        description: description.to_string(),
    })
}

fn try_list_requested_paths(
    lines: &[String],
    closure_paths: &BTreeSet<String>,
) -> Result<Vec<String>, String> {
    let mut paths = Vec::new();
    for line in lines {
        if !closure_paths.contains(line) {
            return Err(format!("{line} is no path of the closure"));
        }
        paths.push(line.trim_start_matches('/').to_owned());
    }
    Ok(paths)
}

fn tenths_text(tenths: u64) -> String {
    format!("{}.{}", tenths / 10, tenths % 10)
}

fn progress_line(sent_bytes: u64, start: Instant) -> String {
    let seconds = start.elapsed().as_secs().max(1);
    let rate_text = sent_bytes / seconds / MEGABYTE;
    let sent_text = tenths_text(sent_bytes / TENTH_GIGABYTE);
    format!("cymenixos: deployment: closure paths {sent_text} GB sent, {rate_text} MB/s")
}

fn try_copy_with_progress(
    source: &mut impl io::Read,
    target: &mut impl Write,
) -> Result<(), Error> {
    let start = Instant::now();
    let mut buffer = vec![0_u8; 1 << 20];
    let mut sent_bytes: u64 = 0;
    let mut last_report = Instant::now();
    loop {
        let count = source
            .read(&mut buffer)
            .map_err(|error| server_error("tar", &error))?;
        if count == 0 {
            return Ok(());
        }
        let chunk = buffer
            .get(..count)
            .ok_or_else(|| server_error("tar", &"a read beyond its buffer"))?;
        target
            .write_all(chunk)
            .map_err(|error| server_error("closure socket", &error))?;
        sent_bytes += count as u64;
        if last_report.elapsed() >= PROGRESS_INTERVAL {
            writeln!(io::stderr(), "{}", progress_line(sent_bytes, start))
                .map_err(|error| server_error("standard error", &error))?;
            last_report = Instant::now();
        }
    }
}

fn try_read_request(stream: &UnixStream) -> Result<Vec<String>, Error> {
    let mut reader = BufReader::new(stream);
    let mut lines = Vec::new();
    loop {
        let mut line = String::new();
        let byte_count = reader
            .read_line(&mut line)
            .map_err(|error| server_error("closure socket", &error))?;
        let path = line.trim_end_matches('\n');
        if byte_count == 0 || path.is_empty() {
            return Ok(lines);
        }
        lines.push(path.to_owned());
    }
}

fn try_serve(mut stream: UnixStream, closure_paths: &BTreeSet<String>) -> Result<(), Error> {
    stream
        .set_nonblocking(false)
        .map_err(|error| server_error("closure socket", &error))?;
    let lines = try_read_request(&stream)?;
    let paths = try_list_requested_paths(&lines, closure_paths)
        .map_err(|description| server_error("closure socket", &description))?;
    let mut archive = Command::new("tar")
        .arg("--create")
        .arg("--directory")
        .arg("/")
        .args(&paths)
        .stdout(Stdio::piped())
        .spawn()
        .map_err(|error| server_error("tar", &error))?;
    let mut archive_output = archive
        .stdout
        .take()
        .ok_or_else(|| server_error("tar", &"no output"))?;
    let copy_result = try_copy_with_progress(&mut archive_output, &mut stream);
    drop(stream);
    let status = archive
        .wait()
        .map_err(|error| server_error("tar", &error))?;
    if !status.success() {
        return Err(server_error("tar", &status));
    }
    copy_result
}

fn try_accept(
    listener: &UnixListener,
    stop: &AtomicBool,
    closure_paths: &BTreeSet<String>,
) -> Result<(), Error> {
    while !stop.load(Ordering::SeqCst) {
        match listener.accept() {
            Ok((stream, _)) => try_serve(stream, closure_paths)?,
            Err(error) if error.kind() == ErrorKind::WouldBlock => thread::sleep(ACCEPTANCE_PAUSE),
            Err(error) => return Err(server_error("closure socket", &error)),
        }
    }
    Ok(())
}

impl TryFrom<ClosureServing> for ClosureServer {
    type Error = Error;

    fn try_from(serving: ClosureServing) -> Result<Self, Self::Error> {
        let ClosureServing { socket, closure } = serving;
        let store_paths_file = format!("{closure}/{STORE_PATHS_FILE_NAME}");
        let store_paths_text = fs::read_to_string(&store_paths_file)
            .map_err(|error| server_error(&store_paths_file, &error))?;
        let closure_paths: BTreeSet<String> = store_paths_text.lines().map(str::to_owned).collect();
        let socket_text = socket.display().to_string();
        match fs::remove_file(&socket) {
            Ok(()) => {}
            Err(error) if error.kind() == ErrorKind::NotFound => {}
            Err(error) => return Err(server_error(&socket_text, &error)),
        }
        let listener =
            UnixListener::bind(&socket).map_err(|error| server_error(&socket_text, &error))?;
        listener
            .set_nonblocking(true)
            .map_err(|error| server_error(&socket_text, &error))?;
        let stop = Arc::new(AtomicBool::new(false));
        let thread_stop = Arc::clone(&stop);
        let handle = thread::spawn(move || try_accept(&listener, &thread_stop, &closure_paths));
        Ok(Self {
            socket,
            stop,
            handle,
        })
    }
}

impl ClosureServer {
    pub(crate) fn socket(&self) -> &PathBuf {
        &self.socket
    }

    pub(crate) fn try_finish(self) -> Result<(), Error> {
        self.stop.store(true, Ordering::SeqCst);
        let socket_text = self.socket.display().to_string();
        let outcome = self
            .handle
            .join()
            .map_err(|_| server_error(&socket_text, &"the server thread panicked"))?;
        match fs::remove_file(&self.socket) {
            Ok(()) => {}
            Err(error) if error.kind() == ErrorKind::NotFound => {}
            Err(error) => return Err(server_error(&socket_text, &error)),
        }
        outcome
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_request_for_paths_of_the_closure_yields_them_relative_to_the_root() {
        let closure_paths: BTreeSet<String> = ["/nix/store/a-first".to_owned()].into();
        let lines = vec!["/nix/store/a-first".to_owned()];

        let paths = try_list_requested_paths(&lines, &closure_paths);

        assert_eq!(paths, Ok(vec!["nix/store/a-first".to_owned()]));
    }

    #[test]
    fn a_request_for_a_path_outside_the_closure_is_refused() {
        let closure_paths: BTreeSet<String> = ["/nix/store/a-first".to_owned()].into();
        let lines = vec!["/etc/shadow".to_owned()];

        let paths = try_list_requested_paths(&lines, &closure_paths);

        assert_eq!(
            paths,
            Err("/etc/shadow is no path of the closure".to_owned())
        );
    }
}
