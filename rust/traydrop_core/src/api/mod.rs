//! Public API entrypoints for `traydrop_core`.

use crate::error::CoreError;

/// Return the crate version string.
pub fn version() -> &'static str {
    env!("CARGO_PKG_VERSION")
}

/// Run a health check on the core library.
pub fn ping() -> Result<&'static str, CoreError> {
    Ok("pong")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ping_returns_pong() {
        assert_eq!(ping(), Ok("pong"));
    }

    #[test]
    fn version_is_non_empty() {
        assert!(!version().is_empty());
    }
}
