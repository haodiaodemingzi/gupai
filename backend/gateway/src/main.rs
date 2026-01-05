use anyhow::Result;
use tracing::info;

#[tokio::main]
async fn main() -> Result<()> {
    // Load .env file
    dotenv::dotenv().ok();

    // Initialize tracing
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info")),
        )
        .init();

    info!("Starting gateway service...");

    // TODO: Initialize database connection
    // TODO: Initialize Redis connection
    // TODO: Setup HTTP routes
    // TODO: Setup WebSocket handler

    info!("Gateway service started");

    Ok(())
}
