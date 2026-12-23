# npm_package

Installs or removes an npm package. The legacy `nodejs_npm` alias is retained.

## Actions

| Action       | Description                                                |
| ------------ | ---------------------------------------------------------- |
| `:install`   | Installs or updates an npm package. Default.               |
| `:uninstall` | Uninstalls an npm package if present.                      |
| `:remove`    | Alias-style remove action for uninstalling an npm package. |

## Properties

| Property      | Type                | Default       | Description                                                             |
| ------------- | ------------------- | ------------- | ----------------------------------------------------------------------- |
| `package`     | String              | name property | npm package name.                                                       |
| `version`     | String              | `nil`         | npm package version.                                                    |
| `path`        | String              | `nil`         | Local project path. Omit for global installs.                           |
| `url`         | String              | `nil`         | Package URL or git source.                                              |
| `json`        | String, true, false | `nil`         | Install from `package.json` or a provided JSON/tarball source.          |
| `registry`    | String              | `nil`         | Registry URL passed as `npm_config_registry`.                           |
| `npm_token`   | String              | `nil`         | Sensitive NPM token exposed as `NPM_TOKEN`.                             |
| `options`     | Array               | `[]`          | Extra npm CLI options.                                                  |
| `user`        | String              | `nil`         | User for the npm command.                                               |
| `group`       | String              | `nil`         | Group for the npm command.                                              |
| `live_stream` | true, false         | `false`       | Streams npm output to the Chef log.                                     |
| `node_env`    | String              | `nil`         | `NODE_ENV` value for the npm command.                                   |
| `auto_update` | true, false         | `true`        | Skip when already installed if false. See project defaults below.       |

Package checks use the same user, group and registry as npm commands.
With `auto_update false`, missing or invalid packages still trigger installation.

## Examples

```ruby
npm_package 'express'
```

```ruby
npm_package 'async' do
  version '0.6.2'
end
```

```ruby
nodejs_npm 'mocha' do
  options ['--production']
end
```

Use npm's `github:owner/repo` form for GitHub sources. The legacy
`github owner/repo` form is still accepted.

## Project installs

With `json true`, provide a project `path`. The default `auto_update` for
projects is false. Changed manifests, lockfiles, .npmrc, NODE_ENV, registry or options
trigger installation. A failed `npm ls --depth=0` check repairs missing
dependencies. Set `auto_update true` to reinstall every converge.

Use `ci true` with `json true` to run npm ci against a committed lockfile.
Set `timeout` to a positive number of seconds for npm install, ci or uninstall.
