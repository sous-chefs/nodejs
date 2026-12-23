# frozen_string_literal: true

module NodeJs
  module Helper
    def default_install_method
      case node['platform_family']
      when 'debian', 'rhel', 'fedora', 'amazon', 'mac_os_x', 'suse'
        'package'
      when 'windows'
        'chocolatey'
      else
        'source'
      end
    end

    def default_packages(install_repository)
      case node['platform_family']
      when 'debian'
        install_repository ? ['nodejs'] : %w(nodejs npm nodejs-dev)
      when 'rhel', 'fedora', 'amazon'
        install_repository ? %w(nodejs nodejs-devel) : %w(nodejs npm nodejs-devel)
      when 'suse'
        %w(nodejs npm nodejs-devel)
      when 'mac_os_x'
        ['node']
      else
        ['nodejs']
      end
    end

    def default_build_packages
      case node['platform_family']
      when 'rhel', 'fedora', 'amazon'
        %w(openssl-devel python3 tar)
      when 'debian'
        %w(libssl-dev python3)
      else
        %w(python3)
      end
    end

    def dnf_python_package?(package_name)
      package_name == 'python3' && platform_family?('rhel', 'fedora', 'amazon')
    end

    def default_make_threads
      node['cpu'] ? node['cpu']['total'].to_i : 2
    end

    def node_major_from_version(version)
      version.to_s.split('.').first
    end

    def nodejs_arch
      machine = node['kernel']['machine']

      case machine
      when /armv6l/
        'arm-pi'
      when /aarch64|arm64/i
        'arm64'
      when /x86_64|amd64/i
        'x64'
      when /\d86/
        'x86'
      else
        machine
      end
    end

    def nodejs_binary_checksum(checksums)
      checksums["linux_#{nodejs_arch}"]
    end

    def nodejs_source_url(version, prefix_url, source_url)
      source_url || ::URI.join("#{prefix_url.delete_suffix('/')}/", "v#{version}/", "node-v#{version}.tar.gz").to_s
    end

    def nodejs_binary_url(version, prefix_url, binary_url)
      binary_url || ::URI.join("#{prefix_url.delete_suffix('/')}/", "v#{version}/", "node-v#{version}-linux-#{nodejs_arch}.tar.gz").to_s
    end

    def npm_dist(version, url = nil)
      return { 'url' => url } if url

      require 'open-uri'
      require 'json'
      result = JSON.parse(URI.parse("https://registry.npmjs.org/npm/#{version}").read, max_nesting: false)
      ret = { 'url' => result['dist']['tarball'], 'version' => result.fetch('version'), 'shasum' => result['dist']['shasum'] }
      Chef::Log.debug("Npm dist #{ret}")
      ret
    end

    def npm_list(package, path = nil, environment = {}, timeout = nil, user: nil, group: nil)
      require 'json'
      args = ['npm', 'list', package, '-json']
      args << '-global' unless path
      options = { cwd: path, environment: environment }
      options[:timeout] = timeout if timeout
      options[:user] = user if user
      options[:group] = group if group
      cmd = Mixlib::ShellOut.new(*args, **options)

      begin
        JSON.parse(cmd.run_command.stdout, max_nesting: false)
      rescue JSON::ParserError => e
        Chef::Log.error("nodejs::library::nodejs_helper::npm_list exception #{e}")
        {}
      end
    end

    def url_valid?(list, package)
      require 'open-uri'

      begin
        URI.parse(list.fetch(package, {}).fetch('resolved'))
      rescue KeyError
        # the package may have been installed without using a url
        true
      rescue URI::InvalidURIError
        false
      end
    end

    def version_valid?(list, package, version)
      (version ? list[package]['version'] == version : true)
    end

    def npm_package_installed?(package, version = nil, path = nil, environment = {}, timeout = nil, user: nil, group: nil, allow_invalid: false)
      list = npm_list(package, path, environment, timeout, user: user, group: group)['dependencies']
      entry = list && list[package]
      return false unless entry.is_a?(Hash)
      return false if entry['missing'] || (entry['invalid'] && !allow_invalid)

      version_valid?(list, package, version) && url_valid?(list, package)
    end
  end
end
