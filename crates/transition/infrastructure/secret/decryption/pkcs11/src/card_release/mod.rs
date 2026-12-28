use std::io;
use std::io::Read as _;
use std::io::Write as _;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::time::Duration;

use rustix::process::Gid;
use rustix::process::Uid;

const RELEASE_REQUEST: &[u8] = b"SCD KILLSCD\nBYE\n";
const REFUSAL_PREFIX: &str = "ERR";
const REPLY_LIMIT: Duration = Duration::from_secs(10);

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct AgentOwner {
    pub user: Uid,
    pub group: Gid,
}

#[must_use]
pub fn maybe_refusal(reply: &str) -> Option<&str> {
    reply.lines().find(|line| line.starts_with(REFUSAL_PREFIX))
}

fn try_exchange(agent_socket: &Path) -> io::Result<String> {
    let mut stream = UnixStream::connect(agent_socket)?;
    stream.set_read_timeout(Some(REPLY_LIMIT))?;
    stream.write_all(RELEASE_REQUEST)?;
    let mut reply = String::new();
    stream.read_to_string(&mut reply)?;
    Ok(reply)
}

fn try_assume_owner(owner: AgentOwner) -> io::Result<()> {
    rustix::thread::set_thread_res_gid(owner.group, owner.group, owner.group)?;
    rustix::thread::set_thread_res_uid(owner.user, owner.user, owner.user)?;
    Ok(())
}

pub fn try_release_card(agent_socket: &Path, maybe_owner: Option<AgentOwner>) -> io::Result<()> {
    let reply = std::thread::scope(|scope| {
        scope
            .spawn(|| {
                if let Some(owner) = maybe_owner {
                    try_assume_owner(owner)?;
                }
                try_exchange(agent_socket)
            })
            .join()
            .unwrap_or_else(|_| Err(io::Error::other("the thread of the release ended early")))
    })?;
    match maybe_refusal(&reply) {
        Some(refusal) => Err(io::Error::other(refusal.to_owned())),
        None => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use std::io::BufRead as _;
    use std::io::BufReader;
    use std::os::unix::net::UnixListener;

    use super::*;

    fn agent_factory(socket: &Path, reply: &'static str) -> std::thread::JoinHandle<Vec<String>> {
        let listener = UnixListener::bind(socket).expect("bind");
        std::thread::spawn(move || {
            let (mut stream, _) = listener.accept().expect("accept");
            stream
                .write_all(b"OK Pleased to meet you\n")
                .expect("greeting");
            let reader = BufReader::new(stream.try_clone().expect("clone"));
            let mut requests = Vec::new();
            for line in reader.lines() {
                let line = line.expect("line");
                let is_farewell = line == "BYE";
                requests.push(line);
                if is_farewell {
                    break;
                }
                stream.write_all(reply.as_bytes()).expect("reply");
            }
            stream
                .write_all(b"OK closing connection\n")
                .expect("farewell");
            requests
        })
    }

    #[test]
    fn a_release_asks_the_agent_to_end_its_scdaemon_and_says_goodbye() {
        let directory = std::env::temp_dir().join(format!("card_release.{}", std::process::id()));
        std::fs::create_dir_all(&directory).expect("directory");
        let socket = directory.join("granted");
        let agent = agent_factory(&socket, "OK\n");

        let outcome = try_release_card(&socket, None);

        let requests = agent.join().expect("agent");
        std::fs::remove_dir_all(&directory).expect("removal");
        assert!(outcome.is_ok());
        assert_eq!(requests, vec!["SCD KILLSCD".to_owned(), "BYE".to_owned()]);
    }

    #[test]
    fn a_release_the_agent_refuses_fails_with_its_refusal() {
        let directory = std::env::temp_dir().join(format!("card_refusal.{}", std::process::id()));
        std::fs::create_dir_all(&directory).expect("directory");
        let socket = directory.join("refused");
        let agent = agent_factory(&socket, "ERR 67108881 Forbidden\n");

        let outcome = try_release_card(&socket, None);

        agent.join().expect("agent");
        std::fs::remove_dir_all(&directory).expect("removal");
        let refusal = outcome.expect_err("refusal").to_string();
        assert_eq!(refusal, "ERR 67108881 Forbidden");
    }

    #[test]
    fn a_release_without_an_agent_fails_as_absent() {
        let socket = Path::new("/nonexistent/cymenixos/S.gpg-agent");

        let outcome = try_release_card(socket, None);

        let kind = outcome.expect_err("absence").kind();
        assert_eq!(kind, io::ErrorKind::NotFound);
    }

    #[test]
    fn a_reply_without_an_error_line_contains_no_refusal() {
        let reply = "OK Pleased to meet you\nOK\nOK closing connection\n";

        let refusal = maybe_refusal(reply);

        assert_eq!(refusal, None);
    }
}
