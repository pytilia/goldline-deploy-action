# Goldline Deploy

Deploy to [Goldline](https://portal.goldline.tech) from a GitHub workflow.

This action is a thin wrapper over the `goldline` CLI. It authenticates as a
Goldline Robot, so a workflow can push an image, register a service version,
upload its manifest and start a deployment without a person signed in.

Work in progress: usage instructions follow as the action takes shape.

## Licensing

The files in this repository are MIT-licensed (see [LICENSE](LICENSE)). The
`goldline` CLI the action installs is proprietary, © Pytilia Ltd.
