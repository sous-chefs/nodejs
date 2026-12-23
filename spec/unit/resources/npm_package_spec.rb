# frozen_string_literal: true

require 'spec_helper'

describe 'npm_package' do
  step_into :npm_package, :nodejs_npm
  platform 'ubuntu', '24.04'

  context 'with a locked project' do
    recipe do
      npm_package 'application' do
        path '/opt/fixture'
        json true
        ci true
        timeout 180
      end
    end

    it { is_expected.to run_execute('install NPM package application').with(command: %w(npm ci), cwd: '/opt/fixture', timeout: 180) }

    it 'skips an unchanged project with satisfied dependencies' do
      allow(File).to receive(:directory?).and_call_original
      allow(File).to receive(:directory?).with('/opt/fixture/node_modules').and_return(true)
      allow(File).to receive(:file?).and_call_original
      allow(File).to receive(:file?).with(/npm-project-/).and_return(true)
      allow(File).to receive(:read).and_call_original
      allow(File).to receive(:read).with(/npm-project-/).and_return(Digest::SHA256.hexdigest([nil, nil, nil, nil, nil, true].join("\0")))
      stubs_for_provider('npm_package[application]') do |provider|
        allow(provider).to receive(:shell_out).with('npm', 'ls', '--depth=0', hash_including(timeout: 180)).and_return(double(exitstatus: 0))
      end
      is_expected.not_to run_execute('install NPM package application')
    end
  end

  context 'with invalid CI configuration' do
    recipe do
      npm_package 'application' do
        ci true
      end
    end

    it { expect { chef_run }.to raise_error(/ci requires json true/) }
  end

  context 'install as an application account with a custom registry' do
    recipe do
      npm_package 'express' do
        user 'app'
        group 'web'
        registry 'https://npm.example.org/'
        auto_update false
      end
    end

    it 'runs the installed check and installation with the same account and registry' do
      allow(Dir).to receive(:home).and_call_original
      allow(Dir).to receive(:home).with('app').and_return('/home/app')
      env = { 'USER' => 'app', 'HOME' => '/home/app', 'npm_config_registry' => 'https://npm.example.org/' }
      allow(Mixlib::ShellOut).to receive(:new).and_call_original
      expect(Mixlib::ShellOut).to receive(:new).with('npm', 'list', 'express', '-json', '-global',
                                                    hash_including(user: 'app', group: 'web', environment: env))
                                               .and_return(double(run_command: double(stdout: '{}')))
      is_expected.to run_execute('install NPM package express').with(user: 'app', group: 'web', environment: env)
    end
  end

  context 'when removing an invalid dependency' do
    recipe do
      npm_package 'express' do
        action :remove
      end
    end

    it 'keeps invalid packages eligible for removal' do
      stubs_for_provider('npm_package[express]') do |provider|
        allow(provider).to receive(:npm_list).and_return('dependencies' => { 'express' => { 'invalid' => true } })
      end
      is_expected.to run_execute('uninstall NPM package express')
    end
  end

  context 'install a global package' do
    recipe do
      npm_package 'express'
    end

    it { is_expected.to run_execute('install NPM package express').with(command: ['npm', 'install', '-global', 'express']) }
  end

  context 'install a versioned package' do
    recipe do
      npm_package 'async' do
        version '0.6.2'
        options ['--production', '--fetch-retries', 3]
      end
    end

    it { is_expected.to run_execute('install NPM package async').with(command: ['npm', 'install', '-global', '--production', '--fetch-retries', '3', 'async@0.6.2']) }
  end

  context 'install with the legacy alias' do
    recipe do
      nodejs_npm 'mocha'
    end

    it { is_expected.to run_execute('install NPM package mocha').with(command: ['npm', 'install', '-global', 'mocha']) }
  end

  context 'install from a legacy GitHub source' do
    recipe do
      npm_package 'request' do
        url 'github mikeal/request'
      end
    end

    it { is_expected.to run_execute('install NPM package request').with(command: ['npm', 'install', '-global', 'github:mikeal/request']) }
  end

  context 'install from a Windows path containing spaces' do
    platform 'windows', '2022'

    recipe do
      npm_package 'request' do
        url 'C:\Package Cache\request.tgz'
      end
    end

    it { is_expected.to run_execute('install NPM package request').with(command: ['npm', 'install', '-global', 'C:\Package Cache\request.tgz']) }
  end
end
