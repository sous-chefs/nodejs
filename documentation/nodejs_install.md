# nodejs_install

Installs Node.js from packages, official binaries, source, or Chocolatey.

## Actions

| Action     | Description                                               |
| ---------- | --------------------------------------------------------- |
| `:install` | Installs Node.js. Default.                                |
| `:remove`  | Removes artifacts created by the selected install method. |

## Properties

| Property                  | Type                 | Default                        | Description                                                  |
| ------------------------- | -------------------- | ------------------------------ | ------------------------------------------------------------ |
| `version`                 | String               | `'24.15.0'`                    | Node.js version for source, binary, and Chocolatey installs. |
| `install_method`          | String               | platform default               | One of `package`, `binary`, `source`, or `chocolatey`.       |
| `install_repository`      | true, false          | `true`                         | Configures NodeSource repositories for package installs.     |
| `packages`                | Array, nil           | platform default               | Package names to install for package installs.               |
| `package_action`          | Symbol, String       | `:install`                     | Action passed to package resources.                          |
| `package_options`         | String, nil          | `nil`                          | Options passed to package resources.                         |
| `disable_dnf_module`      | true, false          | `install_repository`           | Defaults to `install_repository` on EL/Fedora 8+.            |
| `prefix_url`              | String               | `'<https://nodejs.org/dist/'`> | Mirror base URL with an optional trailing slash.             |
| `source_url`              | String, nil          | `nil`                          | Override URL for source installs.                            |
| `source_checksum`         | String, nil          | official v24.15.0 checksum     | Source tarball checksum.                                     |
| `binary_url`              | String, nil          | `nil`                          | Override URL for binary installs.                            |
| `binary_checksums`        | Hash                 | official v24.15.0 checksums    | Binary checksums by architecture key.                        |
| `append_env_path`         | true, false          | `true`                         | Passed to `ark` for binary installs.                         |
| `make_threads`            | Integer, String, nil | CPU count                      | Parallel make jobs for source installs.                      |
| `build_packages`          | Array, nil           | platform default               | Build dependency package list for source installs.           |
| `chocolatey_package_name` | String               | `'nodejs-lts'`                 | Chocolatey package name for Windows installs.                |

## Examples

```ruby
nodejs_install 'nodejs'
```

```ruby
nodejs_install 'nodejs from source' do
  install_method 'source'
  make_threads 4
end
```

```ruby
nodejs_install 'nodejs from binary' do
  install_method 'binary'
end
```

## Selecting an installation

For package installs, `version` selects the NodeSource major repository.
Use `package_versions 'nodejs' => '22.1.0-1nodesource1'` with `version '22.1.0'`
to pin the complete package release when available. Use the package manager's
normal options if a downgrade requires explicit approval.

Set `binary_checksum` to the SHA256 of a custom `binary_url`. It takes
precedence over the architecture map. AMD64 and ARM64 aliases resolve to
the same Linux binaries as x86_64 and aarch64.

Source builds keep separate versioned directories in the Chef cache.
Returning to a previously built release runs make install when the active
/usr/local/bin/node differs.

Use `repository_name` to manage a named source across installation and removal.
On Debian and Ubuntu, use names that remain distinct after Chef replaces
dots with underscores in APT preference filenames. For example, `runtime.22`
and `runtime_22` share a preference file and cannot be managed independently.
The repository's APT keyring uses the same name under `/etc/apt/keyrings`. The default
name is `nodesource`. Set `repository_major` to select a major stream
independently of the upstream archive version. Distribution-only installs
preserve their DNF module by default. Set `disable_dnf_module true` to override.

Use `package_actions` to upgrade the runtime independently of development
packages. Use `package_options_by_name` for provider flags that apply only
to specific packages. Each hash uses string package names and falls back to
the corresponding `package_action` or `package_options` setting.

```ruby
nodejs_install 'runtime' do
  repository_major 22
  package_actions 'nodejs' => :upgrade
  package_options_by_name 'nodejs' => '--best'
end
```
