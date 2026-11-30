pub mod parts;

use std::io::Write;
use std::net::TcpStream;

use lighting_application::port::lighting_connection;
use lighting_core_lighting::color::Color;
use lighting_core_lighting::controller::Controller;
use lighting_core_lighting::mode_settings::ModeSettings;

use crate::Error;
use crate::controller_record::ControllerRecord;
use crate::packet::Packet;
use crate::packet::parts::PacketParts;
use crate::packet_kind::PacketKind;
use crate::reader::Reader;
use crate::record_source::RecordSource;
use crate::writer::Writer;
use parts::ConnectionParts;

#[derive(Debug)]
pub struct Connection {
    stream: TcpStream,
    version: u32,
    records: Vec<ControllerRecord>,
}

impl From<ConnectionParts> for Connection {
    fn from(parts: ConnectionParts) -> Self {
        let ConnectionParts { stream, version } = parts;
        Self {
            stream,
            version,
            records: Vec::new(),
        }
    }
}

impl Connection {
    fn try_device_index(controller_index: usize) -> Result<u32, Error> {
        u32::try_from(controller_index).map_err(|_| Error::Magnitude {
            subject: "the index of a controller".to_owned(),
        })
    }

    fn try_send(
        &mut self,
        controller_index: usize,
        kind: PacketKind,
        payload: Vec<u8>,
    ) -> Result<(), Error> {
        let device_index = Self::try_device_index(controller_index)?;
        let packet = Packet::from(PacketParts {
            device_index,
            code: kind.code(),
            payload,
        });
        let bytes = packet.try_bytes()?;
        self.stream
            .write_all(&bytes)
            .map_err(|error| Error::Transmission {
                description: error.to_string(),
            })
    }

    fn try_receive(&mut self, kind: PacketKind) -> Result<Packet, Error> {
        loop {
            let packet = Packet::try_receive(&mut self.stream)?;
            if packet.code() == kind.code() {
                return Ok(packet);
            }
        }
    }

    fn try_record(&self, controller_index: usize) -> Result<&ControllerRecord, Error> {
        self.records
            .get(controller_index)
            .ok_or(Error::ControllerAbsence { controller_index })
    }
}

impl lighting_connection::LightingConnection for Connection {
    type Error = Error;

    fn try_read_controllers(&mut self) -> Result<Vec<Controller>, Self::Error> {
        self.try_send(0, PacketKind::ControllerCount, Vec::new())?;
        let count_packet = self.try_receive(PacketKind::ControllerCount)?;
        let mut count_reader = Reader::from(count_packet.payload());
        let count = count_reader.try_u32()?;
        let mut records = Vec::new();
        for device_index in 0..count {
            let controller_index = usize::try_from(device_index).map_err(|_| Error::Magnitude {
                subject: "the count of the controllers".to_owned(),
            })?;
            let version_bytes = self.version.to_le_bytes().to_vec();
            self.try_send(controller_index, PacketKind::ControllerData, version_bytes)?;
            let packet = self.try_receive(PacketKind::ControllerData)?;
            let mut reader = Reader::from(packet.payload());
            let source = RecordSource {
                reader: &mut reader,
                version: self.version,
            };
            let record = ControllerRecord::try_from(source)?;
            records.push(record);
        }
        let controllers = records
            .iter()
            .map(|record| record.try_controller(self.version))
            .collect::<Result<Vec<_>, _>>()?;
        self.records = records;
        Ok(controllers)
    }

    fn try_resize_zone(
        &mut self,
        controller_index: usize,
        zone_index: usize,
        size: u32,
    ) -> Result<(), Self::Error> {
        let zone = i32::try_from(zone_index).map_err(|_| Error::Magnitude {
            subject: "the index of a zone".to_owned(),
        })?;
        let zone_size = i32::try_from(size).map_err(|_| Error::Magnitude {
            subject: "the size of a zone".to_owned(),
        })?;
        let mut writer = Writer::from(());
        writer.push_i32(zone);
        writer.push_i32(zone_size);
        let payload = writer.bytes().to_vec();
        self.try_send(controller_index, PacketKind::ZoneResize, payload)
    }

    fn try_update_mode(
        &mut self,
        controller_index: usize,
        mode_index: usize,
        settings: &ModeSettings,
    ) -> Result<(), Self::Error> {
        let record = self.try_record(controller_index)?;
        let mode = record.maybe_mode(mode_index).ok_or(Error::ModeAbsence {
            controller_index,
            mode_index,
        })?;
        let updated_mode = mode.updated(settings);
        let request = updated_mode.try_request(mode_index, self.version)?;
        let payload = request.bytes().to_vec();
        self.try_send(controller_index, PacketKind::ModeUpdate, payload)
    }

    fn try_update_colors(
        &mut self,
        controller_index: usize,
        colors: &[Color],
    ) -> Result<(), Self::Error> {
        let mut writer = Writer::from(());
        writer.try_push_colors(colors)?;
        let request = writer.try_sized()?;
        let payload = request.bytes().to_vec();
        self.try_send(controller_index, PacketKind::LedUpdate, payload)
    }
}
