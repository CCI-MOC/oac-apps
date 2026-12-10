<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# cluster-version

Manage OpenShift cluster version and upgrade channel

## Values

### Release

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| release | object | See the individual settings below. | Settings for release. |
| release.channel | string | `""` | Update channel for release. |
| release.version | string | `""` | Version selected for release. |
