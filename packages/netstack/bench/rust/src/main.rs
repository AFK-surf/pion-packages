use smoltcp::iface::{Config, Interface, SocketSet};
use smoltcp::phy::{Device, DeviceCapabilities, Medium, RxToken, TxToken};
use smoltcp::socket::tcp;
use smoltcp::time::Instant;
use smoltcp::wire::{HardwareAddress, IpAddress, IpCidr};
use std::cell::RefCell;
use std::collections::VecDeque;
use std::rc::Rc;

type PacketQueue = Rc<RefCell<VecDeque<Vec<u8>>>>;

#[derive(Default)]
struct Link {
    input: PacketQueue,
    output: PacketQueue,
}

struct Rx(Vec<u8>);
struct Tx(PacketQueue);

impl RxToken for Rx {
    fn consume<R, F: FnOnce(&[u8]) -> R>(self, f: F) -> R {
        f(&self.0)
    }
}

impl TxToken for Tx {
    fn consume<R, F: FnOnce(&mut [u8]) -> R>(self, len: usize, f: F) -> R {
        let mut frame = vec![0; len];
        let result = f(&mut frame);
        self.0.borrow_mut().push_back(frame);
        result
    }
}

impl Device for Link {
    type RxToken<'a> = Rx;
    type TxToken<'a> = Tx;

    fn receive(&mut self, _: Instant) -> Option<(Rx, Tx)> {
        let frame = self.input.borrow_mut().pop_front()?;
        Some((Rx(frame), Tx(self.output.clone())))
    }

    fn transmit(&mut self, _: Instant) -> Option<Tx> {
        Some(Tx(self.output.clone()))
    }

    fn capabilities(&self) -> DeviceCapabilities {
        let mut capabilities = DeviceCapabilities::default();
        capabilities.medium = Medium::Ip;
        capabilities.max_transmission_unit = 1500;
        capabilities
    }
}

fn configure(device: &mut Link, addr: IpAddress) -> Interface {
    let mut iface = Interface::new(
        Config::new(HardwareAddress::Ip),
        device,
        Instant::from_millis(0),
    );
    iface.update_ip_addrs(|addresses| addresses.push(IpCidr::new(addr, 24)).unwrap());
    iface
}

fn socket() -> tcp::Socket<'static> {
    let mut socket = tcp::Socket::new(
        tcp::SocketBuffer::new(vec![0; 65536]),
        tcp::SocketBuffer::new(vec![0; 65536]),
    );
    socket.set_ack_delay(None);
    socket.set_congestion_control(tcp::CongestionControl::Reno);
    socket
}

fn main() {
    let source = std::fs::read(std::env::args_os().nth(1).unwrap()).unwrap();
    let total = source.len() * 256;
    let (client_addr, server_addr) = (IpAddress::v4(192, 0, 2, 1), IpAddress::v4(192, 0, 2, 2));
    let mut a = Link::default();
    let mut b = Link {
        input: a.output.clone(),
        output: a.input.clone(),
    };
    let mut alice = configure(&mut a, client_addr);
    let mut bob = configure(&mut b, server_addr);
    let mut client = SocketSet::new(vec![]);
    let mut server = SocketSet::new(vec![]);
    let tx = client.add(socket());
    let rx = server.add(socket());
    server.get_mut::<tcp::Socket>(rx).listen(8000).unwrap();
    client
        .get_mut::<tcp::Socket>(tx)
        .connect(alice.context(), (server_addr, 8000), 50123)
        .unwrap();
    let (mut submitted, mut received) = (0, 0);
    let mut hash = 0xcbf29ce484222325u64;
    let mut data = [0u8; 16384];
    for ms in 0..100_000 {
        let now = Instant::from_millis(ms);
        let outgoing = client.get_mut::<tcp::Socket>(tx);
        if submitted < total && outgoing.may_send() {
            let offset = submitted % source.len();
            submitted += outgoing
                .send_slice(&source[offset..(offset + 16384).min(source.len())])
                .unwrap();
        }
        alice.poll(now, &mut a, &mut client);
        bob.poll(now, &mut b, &mut server);
        let incoming = server.get_mut::<tcp::Socket>(rx);
        if incoming.can_recv() {
            let n = incoming.recv_slice(&mut data).unwrap();
            for byte in &data[..n] {
                hash = (hash ^ u64::from(*byte)).wrapping_mul(0x100000001b3);
            }
            received += n;
            if received == total {
                println!("{received} {hash}");
                return;
            }
        }
    }
    panic!("transfer deadline after {received} bytes");
}
