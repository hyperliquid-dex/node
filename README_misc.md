This file contains optional configuration. Refer to `README.md` the essential information.

## Running as a System Service
Many node operators prefer to run the node as a system service.

Create the system service config file:
```
sudo nano /etc/systemd/system/hl-visor.service
```

Add the required information to the config, replace ALL instances of USERNAME:
```
[Unit]
Description=HL-Visor Non-Validator Service
After=network.target

[Service]
Type=simple
User=USERNAME
WorkingDirectory=/home/USERNAME
ExecStart=/home/USERNAME/hl-visor run-non-validator
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target

```
Enable the service:
```
sudo systemctl enable hl-visor.service
```

Start the service:
```
sudo systemctl start hl-visor
```

And finally to follow the logs use command:
```
journalctl -u hl-visor -f
```

### Running with Docker
To build the node, run:

```bash
docker compose build
```

To run the node, run:

```bash
docker compose up -d
```

The Docker deployment accepts the following environment variables:

| Variable | Default | Description |
| --- | --- | --- |
| `CHAIN` | `Testnet` | Chain to configure: `Testnet` or `Mainnet`. |
| `NODE_ROLE` | `non-validator` | Process role: `non-validator` or `validator`. |
| `REPLICA_CMDS_STYLE` | `recent-actions` | Replica command style: `actions`, `actions-and-responses`, or `recent-actions`. |
| `NODE_EXTRA_ARGS` | unset | Space-separated extra `hl-visor` flags. |

Copy `.env.example` to `.env` and change the values as needed:

```bash
cp .env.example .env
docker compose up -d --build
```

For Mainnet, set `CHAIN=Mainnet` and rebuild the image. Mount or create `override_gossip_config.json` before starting a non-validator; see the Mainnet seed-peer section in `README.md`. Validators also require signer configuration and the setup described there.

The pruner also accepts environment variables:

| Variable | Default | Description |
| --- | --- | --- |
| `PRUNE_RETENTION_HOURS` | `48` | Remove files older than this many hours. Must be a positive integer. |
| `PRUNE_EXCLUDES` | `visor_child_stderr` | Comma-separated directory names to exclude. |
| `PRUNE_DRY_RUN` | `false` | Report matching files without deleting them. |

The pruner runs daily at 03:00 in the container's timezone. Recreate the pruner container after changing these settings so the scheduled job uses the new values.

The Compose stack also supports process and resource limits:

| Variable | Default |
| --- | --- |
| `NODE_MEMORY_LIMIT` | `128g` |
| `NODE_CPUS` | `16` |
| `NODE_PIDS_LIMIT` | `512` |
| `PRUNER_MEMORY_LIMIT` | `512m` |
| `PRUNER_CPUS` | `1` |
| `PRUNER_PIDS_LIMIT` | `64` |

Container logs use Docker's local log driver with size and file-count limits. The node receives a 60-second graceful shutdown period; the pruner receives 30 seconds.
The documented hardware recommendation is 128 GB RAM for both roles and 32 CPUs for validators; increase `NODE_CPUS` accordingly when running a validator.

## Container health checks

The node container is healthy when the `hl-visor` process is running and the shared data directory exists. The pruner container is healthy when the `cron` process is running. These checks do not verify block progress or successful pruning.

Check status with:

```bash
docker compose ps
docker inspect --format '{{json .State.Health}}' "$(docker compose ps -q node)"
docker inspect --format '{{json .State.Health}}' "$(docker compose ps -q pruner)"
```

## Additional Configuration
The default number of gossip peers for non-validating nodes is 8. To configure a different number between 8 and 100 inclusive, put that integer as `n_gossip_peers` in `override_gossip_config.json`. This does not require restarting the node to take effect.

To override the public IP address of the node:
```
echo "1.2.3.4" > ~/hl/override_public_ip_address
```
