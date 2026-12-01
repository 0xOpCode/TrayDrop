//! Error types for `traydrop_core`.

use std::fmt;

/// Errors returned by `traydrop_core` operations.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CoreError {
    /// Input failed validation.
    InvalidInput(String),
    /// Internal state or unexpected failure.
    Internal(String),
}

impl fmt::Display for CoreError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidInput(msg) => write!(f, "invalid input: {msg}"),
            Self::Internal(msg) => write!(f, "internal error: {msg}"),
        }
    }
}

impl std::error::Error for CoreError {}
