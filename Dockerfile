FROM ubuntu:24.04

ARG USERNAME=hluser
ARG USER_UID=10000
ARG USER_GID=$USER_UID

# Define URLs as environment variables
ARG PUB_KEY_URL=https://raw.githubusercontent.com/hyperliquid-dex/node/refs/heads/main/pub_key.asc
ARG CHAIN=Testnet
ARG HL_VISOR_URL=https://binaries.hyperliquid-testnet.xyz/Testnet/hl-visor
ARG HL_VISOR_ASC_URL=https://binaries.hyperliquid-testnet.xyz/Testnet/hl-visor.asc
ENV CHAIN=$CHAIN

# Create user and install dependencies
RUN groupadd --gid $USER_GID $USERNAME \
    && useradd --uid $USER_UID --gid $USER_GID -m $USERNAME \
    && apt-get update -y && apt-get install -y curl gnupg procps \
    && apt-get clean && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /home/$USERNAME/hl/data && chown -R $USERNAME:$USERNAME /home/$USERNAME/hl

USER $USERNAME
WORKDIR /home/$USERNAME

# Configure the default chain
RUN echo "{\"chain\": \"$CHAIN\"}" > /home/$USERNAME/visor.json

# Import GPG public key
RUN curl -o /home/$USERNAME/pub_key.asc $PUB_KEY_URL \
    && gpg --import /home/$USERNAME/pub_key.asc

# Download and verify hl-visor binary
RUN if [ "$CHAIN" != "Testnet" ] && [ "$CHAIN" != "Mainnet" ]; then \
      echo "CHAIN must be Testnet or Mainnet, got: $CHAIN" >&2; exit 2; \
    fi \
    && if [ "$CHAIN" = "Mainnet" ] && [ "$HL_VISOR_URL" = "https://binaries.hyperliquid-testnet.xyz/Testnet/hl-visor" ]; then \
      curl -o /home/$USERNAME/hl-visor https://binaries.hyperliquid.xyz/Mainnet/hl-visor \
      && curl -o /home/$USERNAME/hl-visor.asc https://binaries.hyperliquid.xyz/Mainnet/hl-visor.asc; \
    else \
      curl -o /home/$USERNAME/hl-visor "$HL_VISOR_URL" \
      && curl -o /home/$USERNAME/hl-visor.asc "$HL_VISOR_ASC_URL"; \
    fi \
    && gpg --verify /home/$USERNAME/hl-visor.asc /home/$USERNAME/hl-visor \
    && chmod +x /home/$USERNAME/hl-visor

# Add the runtime entrypoint
COPY --chown=$USER_UID:$USER_GID entrypoint.sh scripts/healthcheck.sh /home/$USERNAME/
RUN chmod 0755 /home/$USERNAME/entrypoint.sh /home/$USERNAME/healthcheck.sh

# Expose gossip ports
EXPOSE 4000-4010

# Run the configured node role
ENTRYPOINT ["/home/hluser/entrypoint.sh"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=2m --retries=3 \
  CMD ["/home/hluser/healthcheck.sh"]
