# Goldline Deploy

Deploy to [Goldline](https://portal.goldline.tech) from a GitHub workflow.

This action is a thin wrapper over the `goldline` CLI. It authenticates as a
Goldline Robot, so a workflow can push an image, register a service version,
upload its manifest and start a deployment without a person signed in.

## Usage

```yaml
steps:
  - uses: actions/checkout@v7
  - name: Build the image
    run: docker build -t my-service:build .
  - name: Push, register and deploy
    uses: pytilia/goldline-deploy-action@v1
    with:
      robot-token: ${{ secrets.GOLDLINE_ROBOT_TOKEN }}
      org-uuid: ${{ vars.GOLDLINE_ORG_UUID }}
      service-uuid: ${{ vars.GOLDLINE_SERVICE_UUID }}
      repo-name: ${{ vars.GOLDLINE_REPO_NAME }}
      version: 1.0.0
      image: my-service:build
      manifest: manifest.json
      deployment: deploy.json
```

The step fails if the deployment fails, so the workflow run reflects what
happened in Goldline.

### Before you start

In Goldline you need:

- a Robot with the editor role on the service, the reader role on the
  application and the editor role on the environment, and one of its tokens
  stored as a repository or environment secret;
- the organisation's container registry configured;
- the service, application, tenant and environment already created.

In the repository you need a service manifest and a deployment request, both
JSON files, as described in the Goldline CI/CD documentation.

## What it does

Every use of the action installs the `goldline` CLI and signs in as the
Robot. The rest is switched on by the inputs you give:

| Stage | Runs when | What happens |
| --- | --- | --- |
| Sign in | Always | Exports the Robot's credentials for the job and runs `goldline docker login` (unless `docker-login` is `"false"`). |
| Push | `image` is set | Tags the image `<registry>/<repo-name>:<version>` and pushes it. |
| Register | `manifest` is set | Registers `version` for `service-uuid`, then uploads the manifest for it. |
| Deploy | `deployment` is set | Starts the deployment, with `version` of `service-uuid` in place of the version in the file, and waits for the result. |

The stages always run in that order. Leave an input out to skip its stage.

## Inputs

| Input | Description |
| --- | --- |
| `robot-token` | Robot token to authenticate with. Pass it from a secret. May be left out on a second use of the action in the same job. |
| `org-uuid` | UUID of the Goldline organisation. Needed to register and to deploy. |
| `version` | Version being released ([SemVer](https://semver.org/)). |
| `service-uuid` | UUID of the service being released. |
| `image` | Locally built image to push, e.g. `my-service:build`. Needs `repo-name` and `version`. |
| `repo-name` | The service's repo name in Goldline, which the image is pushed as. |
| `manifest` | Path to the service manifest (JSON). Needs `service-uuid`, `version` and `org-uuid`. |
| `git-sha` | Commit recorded on the manifest. Defaults to the workflow's commit. |
| `deployment` | Path to the deployment request (JSON). Needs `org-uuid`. |
| `service-versions` | Versions of other services in the deployment request, one `SERVICE_UUID=VERSION` per line. |
| `wait` | Wait for the deployment and fail unless it succeeded. Default `"true"`. |
| `timeout` | Seconds to wait for the deployment. Defaults to the CLI's, 900. |
| `interval` | Seconds between status checks. Defaults to the CLI's, 5. |
| `docker-login` | Log Docker in to the Goldline registry. Default `"true"`. |
| `cli-version` | Version of the `goldline` CLI to install. Default `latest`. |
| `api-url` | Goldline API base URL, if not production's. |
| `registry-host` | Goldline registry host, if not production's. |
| `github-token` | Token used to look up the latest CLI release. Defaults to the workflow's token. |

## Outputs

| Output | Description |
| --- | --- |
| `image` | The image reference that was pushed, if an image was pushed. |
| `deployment-uuid` | UUID of the deployment that was started, if one was. Set even when the deployment then fails. |

## Deployment results

With `wait` on, the step ends with the CLI's exit status:

| Exit status | Meaning |
| --- | --- |
| `0` | The deployment succeeded. |
| `1` | It failed or was rolled back, or its status could not be read. |
| `124` | It was still going when `timeout` ran out. It may still complete. |

A deployment that needs approval in Goldline stays in progress until its
change request is approved, so allow for that in `timeout`.

## Using the CLI directly

After the action has run, `goldline` is on the `PATH` and configured for the
rest of the job, so anything the inputs do not cover is one `run` step away:

```yaml
steps:
  - uses: pytilia/goldline-deploy-action@v1
    with:
      robot-token: ${{ secrets.GOLDLINE_ROBOT_TOKEN }}
      org-uuid: ${{ vars.GOLDLINE_ORG_UUID }}
  - name: Start a deployment without waiting
    run: goldline deploy create deploy.json
```

To install the CLI and nothing else, use
[`pytilia/goldline-action`](https://github.com/pytilia/goldline-action).

## Examples

Complete workflows to copy into `.github/workflows/`:

- [`examples/deploy.yml`](examples/deploy.yml): build, push, register and
  deploy on every push to `main`.
- [`examples/push-image.yml`](examples/push-image.yml): build and push only.
- [`examples/release.yml`](examples/release.yml): release on a tag, then
  deploy to production from a GitHub environment that can require approval.

## Security

- Pass the token from a secret, never from a variable or the workflow file.
- The action exports the token as `GOLDLINE_ROBOT_TOKEN` for the remaining
  steps of the job, which is what lets later steps call `goldline`. Do not
  run untrusted code later in the same job.
- Do not use the action in workflows triggered by pull requests from forks.
  GitHub does not pass secrets to them, and a workflow that can deploy should
  not run unreviewed code.
- Give each pipeline its own Robot with the narrowest roles that do the job,
  and rotate its token before it expires.

## Requirements

GitHub-hosted Linux runners work as they are. Any other runner needs `bash`,
`curl` and `jq`, and Docker for the registry sign-in and the push stage; on a
runner without Docker, set `docker-login` to `"false"` and leave `image` out.

## Development

The action's work is done by the scripts in `scripts/`. The tests run them
against stub commands, so they need neither GitHub nor Goldline:

```sh
tests/run.sh
```

## Licensing

The files in this repository are MIT-licensed (see [LICENSE](LICENSE)). The
`goldline` CLI the action installs is proprietary, © Pytilia Ltd.
