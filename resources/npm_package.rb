# frozen_string_literal: true

require 'digest'

provides :npm_package
unified_mode true

provides :nodejs_npm

property :package, String, name_property: true
property :version, String
property :path, String
property :url, String
property :json, [String, true, false]
property :registry, String
property :npm_token, String, sensitive: true
property :options, Array, default: []
property :user, String
property :group, String
property :live_stream, [false, true], default: false
property :node_env, String
property :auto_update, [true, false], default: lazy { json != true }
property :ci, [true, false], default: false
property :timeout, Integer, callbacks: { 'must be positive' => proc(&:positive?) }

default_action :install

action :install do
  if new_resource.ci && new_resource.json != true
    raise ArgumentError, 'ci requires json true'
  end
  if new_resource.json == true && new_resource.path.to_s.empty?
    raise ArgumentError, 'json true requires a project path'
  end

  operation = new_resource.ci ? 'ci' : 'install'
  execute "install NPM package #{new_resource.package}" do
    cwd new_resource.path
    command ['npm', operation, *npm_options]
    user new_resource.user
    group new_resource.group
    environment npm_env_vars
    timeout new_resource.timeout if new_resource.timeout
    live_stream new_resource.live_stream
    sensitive true if new_resource.npm_token
    not_if { no_auto_update? && (new_resource.json == true ? package_json_installed? : package_installed?) }
  end

  if new_resource.json == true
    file project_marker do
      content lazy { project_fingerprint }
      mode '0600'
      backup false
    end
  end
end

action :uninstall do
  execute "uninstall NPM package #{new_resource.package}" do
    cwd new_resource.path
    command ['npm', 'uninstall', *npm_options]
    user new_resource.user
    group new_resource.group
    environment npm_env_vars
    timeout new_resource.timeout if new_resource.timeout
    live_stream new_resource.live_stream
    sensitive true if new_resource.npm_token
    only_if { package_installed?(allow_invalid: true) }
  end
end

action :remove do
  execute "uninstall NPM package #{new_resource.package}" do
    cwd new_resource.path
    command ['npm', 'uninstall', *npm_options]
    user new_resource.user
    group new_resource.group
    environment npm_env_vars
    timeout new_resource.timeout if new_resource.timeout
    live_stream new_resource.live_stream
    sensitive true if new_resource.npm_token
    only_if { package_installed?(allow_invalid: true) }
  end
end

action_class do
  include NodeJs::Helper

  def npm_env_vars
    env_vars = {}
    env_vars['HOME'] = ::Dir.home(new_resource.user) if new_resource.user
    env_vars['USER'] = new_resource.user if new_resource.user
    env_vars['npm_config_registry'] = new_resource.registry if new_resource.registry
    env_vars['NPM_TOKEN'] = new_resource.npm_token if new_resource.npm_token
    env_vars['NODE_ENV'] = new_resource.node_env if new_resource.node_env

    env_vars
  end

  def package_installed?(allow_invalid: false)
    return new_resource.path && ::File.directory?(::File.join(new_resource.path, 'node_modules')) if new_resource.json == true

    npm_package_installed?(new_resource.package, new_resource.version, new_resource.path, npm_env_vars, new_resource.timeout,
                           user: new_resource.user, group: new_resource.group, allow_invalid: allow_invalid)
  end

  def package_json_installed?
    return false unless new_resource.path && ::File.directory?(::File.join(new_resource.path, 'node_modules'))
    return false unless ::File.file?(project_marker) && ::File.read(project_marker) == project_fingerprint

    options = { cwd: new_resource.path, user: new_resource.user, group: new_resource.group, environment: npm_env_vars }
    options[:timeout] = new_resource.timeout if new_resource.timeout
    shell_out('npm', 'ls', '--depth=0', **options).exitstatus.zero?
  end

  def project_marker
    ::File.join(Chef::Config[:file_cache_path], "npm-project-#{Digest::SHA256.hexdigest(new_resource.path)}")
  end

  def project_fingerprint
    files = %w(package.json package-lock.json npm-shrinkwrap.json .npmrc).map do |name|
      path = ::File.join(new_resource.path, name)
      Digest::SHA256.file(path).hexdigest if ::File.file?(path)
    end
    files << new_resource.registry if new_resource.registry
    Digest::SHA256.hexdigest([*files, new_resource.node_env, new_resource.ci, *new_resource.options].join("\0"))
  end

  def no_auto_update?
    new_resource.package && !new_resource.auto_update
  end

  def npm_options
    options = []
    options << '-global' unless new_resource.path
    options.concat(new_resource.options.map(&:to_s))
    package = npm_package
    options << package if package
    options
  end

  def npm_package
    if new_resource.json
      new_resource.json.is_a?(String) ? new_resource.json : nil
    elsif new_resource.url
      # npm expects a single package spec for a GitHub repository.
      new_resource.url.sub(%r{\Agithub[ \t]+(?=[\w.-]+/[\w.-]+(?:#\S+)?\z)}, 'github:')
    elsif new_resource.package
      new_resource.version ? "#{new_resource.package}@#{new_resource.version}" : new_resource.package
    else
      Chef::Log.error("No good options found to install #{new_resource.package}")
    end
  end
end
