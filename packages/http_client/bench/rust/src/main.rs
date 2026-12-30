//! Head-to-head workload matching `pion_bench`: hyper 1.x client (hyper-util legacy
//! pooled `Client`) against an in-process hyper server over `tokio::io::duplex`,
//! on a single-threaded runtime. `h1` = sequential keep-alive round trips on one
//! pooled HTTP/1.1 connection; `h2` = 100 concurrent streams on one HTTP/2 connection.
use bytes::Bytes;
use http_body_util::{BodyExt, Empty, Full};
use hyper::body::Incoming;
use hyper::service::service_fn;
use hyper::{Request, Response, Uri};
use hyper_util::client::legacy::connect::{Connected, Connection};
use hyper_util::client::legacy::Client;
use hyper_util::rt::{TokioExecutor, TokioIo};
use std::convert::Infallible;
use std::future::Future;
use std::io;
use std::pin::Pin;
use std::task::{Context, Poll};
use tokio::io::DuplexStream;

struct MemStream(TokioIo<DuplexStream>);

impl hyper::rt::Read for MemStream {
    fn poll_read(
        self: Pin<&mut Self>,
        cx: &mut Context<'_>,
        buf: hyper::rt::ReadBufCursor<'_>,
    ) -> Poll<io::Result<()>> {
        Pin::new(&mut self.get_mut().0).poll_read(cx, buf)
    }
}

impl hyper::rt::Write for MemStream {
    fn poll_write(self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &[u8]) -> Poll<io::Result<usize>> {
        Pin::new(&mut self.get_mut().0).poll_write(cx, buf)
    }
    fn poll_flush(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.get_mut().0).poll_flush(cx)
    }
    fn poll_shutdown(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.get_mut().0).poll_shutdown(cx)
    }
}

impl Connection for MemStream {
    fn connected(&self) -> Connected {
        Connected::new()
    }
}

#[derive(Clone)]
struct MemConnector {
    h2: bool,
}

async fn handle(req: Request<Incoming>) -> Result<Response<Full<Bytes>>, Infallible> {
    let body = format!("ok:{}", req.uri().path());
    Ok(Response::builder()
        .header("content-type", "text/plain")
        .body(Full::new(Bytes::from(body)))
        .unwrap())
}

impl tower_service::Service<Uri> for MemConnector {
    type Response = MemStream;
    type Error = io::Error;
    type Future = Pin<Box<dyn Future<Output = Result<MemStream, io::Error>> + Send>>;

    fn poll_ready(&mut self, _cx: &mut Context<'_>) -> Poll<Result<(), Self::Error>> {
        Poll::Ready(Ok(()))
    }

    fn call(&mut self, _uri: Uri) -> Self::Future {
        let (client, server) = tokio::io::duplex(64 * 1024);
        let h2 = self.h2;
        tokio::spawn(async move {
            let io = TokioIo::new(server);
            if h2 {
                let _ = hyper::server::conn::http2::Builder::new(TokioExecutor::new())
                    .max_concurrent_streams(100)
                    .serve_connection(io, service_fn(handle))
                    .await;
            } else {
                let _ = hyper::server::conn::http1::Builder::new()
                    .serve_connection(io, service_fn(handle))
                    .await;
            }
        });
        Box::pin(async move { Ok(MemStream(TokioIo::new(client))) })
    }
}

fn fold(h: i64, v: i64) -> i64 {
    h.wrapping_mul(1099511628211).wrapping_add(v) & 0x0FFF_FFFF_FFFF_FFFF
}

#[derive(Default)]
struct Tally {
    ok: i64,
    errors: i64,
    bytes: i64,
    digest: i64,
}

impl Tally {
    fn add(&mut self, idx: usize, status: u16, body: &[u8]) {
        let mut h = fold(0, idx as i64);
        h = fold(h, status as i64);
        for &b in body {
            h = fold(h, b as i64);
        }
        self.ok += 1;
        self.bytes += body.len() as i64;
        self.digest = (self.digest + h) & 0x0FFF_FFFF_FFFF_FFFF;
    }
}

async fn one(
    client: Client<MemConnector, Empty<Bytes>>,
    uri: String,
) -> Result<(u16, Bytes), String> {
    let req = Request::get(uri).body(Empty::<Bytes>::new()).map_err(|e| e.to_string())?;
    let resp = client.request(req).await.map_err(|e| e.to_string())?;
    let status = resp.status().as_u16();
    let body = resp.into_body().collect().await.map_err(|e| e.to_string())?.to_bytes();
    Ok((status, body))
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mode = args.get(1).cloned().unwrap_or_else(|| "h1".into());
    let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(10000);
    let rt = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
    let t = rt.block_on(async move {
        let mut t = Tally::default();
        if mode == "h2" {
            let client: Client<MemConnector, Empty<Bytes>> = Client::builder(TokioExecutor::new())
                .http2_only(true)
                .build(MemConnector { h2: true });
            let mut set = tokio::task::JoinSet::new();
            let mut next = 0usize;
            let mut done = 0usize;
            while done < n {
                while next < n && set.len() < 100 {
                    let c = client.clone();
                    let i = next;
                    set.spawn(async move { (i, one(c, format!("https://bench.test/item/{i}")).await) });
                    next += 1;
                }
                match set.join_next().await {
                    Some(Ok((i, Ok((st, body))))) => t.add(i, st, &body),
                    _ => t.errors += 1,
                }
                done += 1;
            }
        } else {
            let client: Client<MemConnector, Empty<Bytes>> =
                Client::builder(TokioExecutor::new()).build(MemConnector { h2: false });
            for i in 0..n {
                match one(client.clone(), format!("http://bench.test/item/{i}")).await {
                    Ok((st, body)) => t.add(i, st, &body),
                    Err(_) => t.errors += 1,
                }
            }
        }
        (t, mode)
    });
    let (t, mode) = t;
    println!(
        "mode={} ok={} errors={} bytes={} digest={}",
        mode, t.ok, t.errors, t.bytes, t.digest
    );
}
