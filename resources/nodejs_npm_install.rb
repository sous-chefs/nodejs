# frozen_string_literal: true

provides :nodejs_npm_install
unified_mode true

use '_partial/_nodejs'

property :install_method, String, equal_to: %w(embedded source), default: 'embedded'
property :install_node, [true, false], default: true
property :node_install_method, String, equal_to: %w(package binary source chocolatey), default: 'package'
property :npm_version, String, default: 'latest'
property :npm_url, [String, nil]
property :npm_checksum, [String, nil]
property :make_threads, [Integer, String, nil], default: nil

default_action :install

action :install do
  nodejs_install 'nodejs for npm' do
    install_method new_resource.node_install_method
    version new_resource.version
    prefix_url new_resource.prefix_url
    action :install
    only_if { new_resource.install_node }
  end

  if new_resource.install_method == 'source'
    dist = npm_dist(new_resource.npm_version, new_resource.npm_url)
    ark 'npm' do
      url dist.fetch('url')
      checksum new_resource.npm_checksum if new_resource.npm_checksum
      version dist['version'] || new_resource.npm_version
      home_dir '/usr/local/nodejs-npm'
      extension 'tar.gz'
      action :install
    end

    %w(npm npx).each do |tool|
      link "/usr/local/bin/#{tool}" do
        to "/usr/local/nodejs-npm/bin/#{tool}-cli.js"
      end
    end
  end
end

action :remove do
  if new_resource.install_method == 'source'
    %w(npm npx).each do |tool|
      target = "/usr/local/bin/#{tool}"
      link target do
        action :delete
        only_if { ::File.symlink?(target) && ::File.readlink(target) == "/usr/local/nodejs-npm/bin/#{tool}-cli.js" }
      end
    end
    link '/usr/local/nodejs-npm' do
      action :delete
      only_if { ::File.symlink?('/usr/local/nodejs-npm') && ::File.readlink('/usr/local/nodejs-npm').start_with?('/usr/local/npm-') }
    end
  end
end

action_class do
  include NodeJs::Helper
end
