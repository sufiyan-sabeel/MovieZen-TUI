use base64::Engine;
use sha2::{Digest, Sha256};
use std::io::Read;
use std::path::Path;

// Placeholder until MovieZen-TUI publishes its own release-signing key.
// Generate a key pair, add the private half as the UPDATE_SIGNING_KEY secret and
// replace this constant plus dist/pubkey.pem with the public half.
pub const UPDATE_SIGNING_PUBKEY: [u8; 32] = [
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
];

pub fn verify_signature(content: &str, signature_b64: &str) -> Result<(), String> {
    let signature = base64::engine::general_purpose::STANDARD
        .decode(signature_b64.trim())
        .map_err(|_| "update signature is not valid base64".to_string())?;
    ring::signature::UnparsedPublicKey::new(&ring::signature::ED25519, &UPDATE_SIGNING_PUBKEY)
        .verify(content.as_bytes(), &signature)
        .map_err(|_| "update signature verification failed".to_string())
}

pub fn compute_sha256(path: &Path) -> Result<String, String> {
    let mut file =
        std::fs::File::open(path).map_err(|e| format!("failed to open file for hashing: {e}"))?;
    let mut hasher = Sha256::new();
    let mut buffer = [0u8; 65536];
    loop {
        let bytes_read = file
            .read(&mut buffer)
            .map_err(|e| format!("failed to read file for hashing: {e}"))?;
        if bytes_read == 0 {
            break;
        }
        hasher.update(&buffer[..bytes_read]);
    }
    let hash = hasher.finalize();
    let mut hex_str = String::with_capacity(hash.len() * 2);
    for byte in hash {
        use std::fmt::Write;
        let _ = write!(hex_str, "{byte:02x}");
    }
    Ok(hex_str)
}

pub fn parse_sha256sums(content: &str, expected_filename: &str) -> Result<String, String> {
    let target = expected_filename.trim();
    for line in content.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }

        let mut parts = line.split_whitespace();
        let hash = match parts.next() {
            Some(h) if h.len() == 64 && h.chars().all(|c| c.is_ascii_hexdigit()) => h,
            _ => continue,
        };

        let filename_part = match parts.next() {
            Some(f) => f.trim_start_matches('*'),
            None => continue,
        };

        if filename_part == target || filename_part.ends_with(&format!("/{target}")) {
            return Ok(hash.to_ascii_lowercase());
        }
    }

    Err(format!(
        "checksum for {expected_filename} not found in SHA256SUMS"
    ))
}

pub fn verify_checksum(
    file_path: &Path,
    sha256sums_content: &str,
    expected_filename: &str,
) -> Result<(), String> {
    let expected_hash = parse_sha256sums(sha256sums_content, expected_filename)?;
    let actual_hash = compute_sha256(file_path)?;

    if actual_hash.to_ascii_lowercase() != expected_hash {
        return Err(format!(
            "checksum mismatch for {expected_filename}: expected {expected_hash}, got {actual_hash}"
        ));
    }

    Ok(())
}
#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    #[test]
    fn test_compute_sha256() {
        let mut file = tempfile::NamedTempFile::new().unwrap();
        file.write_all(b"hello world\n").unwrap();
        let hash = compute_sha256(file.path()).unwrap();
        assert_eq!(
            hash,
            "a948904f2f0f479b8f8197694b30184b0d2ed1c1cd2a1ec0fb85d299a192a447"
        );
    }

    #[test]
    fn test_verify_signature_rejects_when_no_key_is_configured() {
        // MovieZen-TUI has not pinned a release-signing key yet, so the constant
        // is a zero placeholder: no signature may verify, and malformed input
        // must be rejected without panicking.
        let sig = "y9St2VPydTgRwUDcqlVSyJp3I7HXIFIOMm0EToJZT6etrPNH5GWXdPZCJSRBG2EcEvr6VslL9jKSFqjovRPLCw==";
        assert!(verify_signature("test-vector-content", sig).is_err());
        assert!(verify_signature("test-vector-content", "not-base64!!").is_err());
        assert!(verify_signature("", sig).is_err());
    }

    #[test]
    fn test_verify_checksum() {
        let mut file = tempfile::NamedTempFile::new().unwrap();
        file.write_all(b"hello world\n").unwrap();
        let sha_file =
            "a948904f2f0f479b8f8197694b30184b0d2ed1c1cd2a1ec0fb85d299a192a447  test.tar.gz\n";
        assert!(verify_checksum(file.path(), sha_file, "test.tar.gz").is_ok());
        assert!(verify_checksum(file.path(), sha_file, "wrong.tar.gz").is_err());
    }
}
