use once_cell::sync::Lazy;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::VecDeque;
use std::fs::File;
use std::io::{BufRead, Error, Read};
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex};
use std::{env, io, thread};
use warp::{Filter, Reply};

const DEFAULT_LISTEN_PORT: u16 = 47898;
const MIN_LISTEN_PORT: u16 = 1024;
const MAX_LISTEN_PORT: u16 = 49151;

pub fn listen_port_from_args<I, S>(args: I) -> u16
where
    I: IntoIterator<Item = S>,
    S: AsRef<str>,
{
    let mut args = args.into_iter();
    while let Some(argument) = args.next() {
        let argument = argument.as_ref();
        let value = if argument == "--port" {
            args.next().map(|value| value.as_ref().to_string())
        } else {
            argument
                .strip_prefix("--port=")
                .map(|value| value.to_string())
        };
        if let Some(value) = value {
            return value
                .parse::<u16>()
                .ok()
                .filter(|port| (MIN_LISTEN_PORT..=MAX_LISTEN_PORT).contains(port))
                .unwrap_or(DEFAULT_LISTEN_PORT);
        }
    }
    DEFAULT_LISTEN_PORT
}

pub fn listen_port() -> u16 {
    listen_port_from_args(env::args().skip(1))
}

#[derive(Debug, Deserialize, Serialize, Clone)]
pub struct StartParams {
    pub path: String,
    pub arg: String,
}

fn sha256_file(path: &str) -> Result<String, Error> {
    let mut file = File::open(path)?;
    let mut hasher = Sha256::new();
    let mut buffer = [0; 4096];

    loop {
        let bytes_read = file.read(&mut buffer)?;
        if bytes_read == 0 {
            break;
        }
        hasher.update(&buffer[..bytes_read]);
    }

    Ok(format!("{:x}", hasher.finalize()))
}

static LOGS: Lazy<Arc<Mutex<VecDeque<String>>>> =
    Lazy::new(|| Arc::new(Mutex::new(VecDeque::with_capacity(100))));
static PROCESS: Lazy<Arc<Mutex<Option<std::process::Child>>>> =
    Lazy::new(|| Arc::new(Mutex::new(None)));

fn start(start_params: StartParams) -> impl Reply {
    if !cfg!(debug_assertions) {
        let sha256 = sha256_file(start_params.path.as_str()).unwrap_or("".to_string());
        if sha256 != env!("TOKEN") {
            return format!("The SHA256 hash of the program requesting execution is: {}. The helper program only allows execution of applications with the SHA256 hash: {}.", sha256,  env!("TOKEN"),);
        }
    }
    stop();
    let mut process = PROCESS.lock().unwrap();
    match Command::new(&start_params.path)
        .stderr(Stdio::piped())
        .arg(&start_params.arg)
        .spawn()
    {
        Ok(child) => {
            *process = Some(child);
            if let Some(ref mut child) = *process {
                let stderr = child.stderr.take().unwrap();
                let reader = io::BufReader::new(stderr);
                thread::spawn(move || {
                    for line in reader.lines() {
                        match line {
                            Ok(output) => {
                                log_message(output);
                            }
                            Err(_) => {
                                break;
                            }
                        }
                    }
                });
            }
            "".to_string()
        }
        Err(e) => {
            log_message(e.to_string());
            e.to_string()
        }
    }
}

fn stop() -> impl Reply {
    let mut process = PROCESS.lock().unwrap();
    if let Some(mut child) = process.take() {
        let _ = child.kill();
        let _ = child.wait();
    }
    *process = None;
    "".to_string()
}

fn log_message(message: String) {
    let mut log_buffer = LOGS.lock().unwrap();
    if log_buffer.len() == 100 {
        log_buffer.pop_front();
    }
    log_buffer.push_back(format!("{}\n", message));
}

fn get_logs() -> impl Reply {
    let log_buffer = LOGS.lock().unwrap();
    let value = log_buffer
        .iter()
        .cloned()
        .collect::<Vec<String>>()
        .join("\n");
    warp::reply::with_header(value, "Content-Type", "text/plain")
}

pub async fn run_service(port: u16) -> anyhow::Result<()> {
    let api_ping = warp::get().and(warp::path("ping")).map(|| env!("TOKEN"));

    let api_start = warp::post()
        .and(warp::path("start"))
        .and(warp::body::json())
        .map(|start_params: StartParams| start(start_params));

    let api_stop = warp::post().and(warp::path("stop")).map(|| stop());

    let api_logs = warp::get().and(warp::path("logs")).map(|| get_logs());

    warp::serve(api_ping.or(api_start).or(api_stop).or(api_logs))
        .run(([127, 0, 0, 1], port))
        .await;

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{listen_port_from_args, DEFAULT_LISTEN_PORT};

    #[test]
    fn uses_default_port_without_an_argument() {
        assert_eq!(
            listen_port_from_args(Vec::<String>::new()),
            DEFAULT_LISTEN_PORT
        );
    }

    #[test]
    fn reads_separate_and_inline_port_arguments() {
        assert_eq!(listen_port_from_args(["--port", "47901"]), 47901);
        assert_eq!(listen_port_from_args(["--port=47902"]), 47902);
    }

    #[test]
    fn rejects_invalid_or_out_of_range_ports() {
        assert_eq!(
            listen_port_from_args(["--port", "invalid"]),
            DEFAULT_LISTEN_PORT
        );
        assert_eq!(
            listen_port_from_args(["--port", "1023"]),
            DEFAULT_LISTEN_PORT
        );
        assert_eq!(
            listen_port_from_args(["--port", "49152"]),
            DEFAULT_LISTEN_PORT
        );
    }
}
