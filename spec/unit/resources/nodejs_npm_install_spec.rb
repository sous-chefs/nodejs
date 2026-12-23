# frozen_string_literal: true

require 'spec_helper'

describe 'nodejs_npm_install' do
  step_into :nodejs_npm_install
  platform 'ubuntu', '24.04'

  context 'embedded npm' do
    recipe do
      nodejs_npm_install 'npm'
    end

    it { is_expected.to install_nodejs_install('nodejs for npm') }
    it { is_expected.not_to install_ark('npm') }
  end

  context 'source npm' do
    recipe do
      nodejs_npm_install 'npm' do
        install_method 'source'
        npm_url 'https://registry.npmjs.org/npm/-/npm-11.0.0.tgz'
        npm_version '11.0.0'
        npm_checksum 'a4f653d79ed140aaad921e8c22a3b585ca85cfdab80d4030f6309e4663a8a1c8'
      end
    end

    it { is_expected.to install_nodejs_install('nodejs for npm') }
    it { is_expected.to install_ark('npm').with(version: '11.0.0', home_dir: '/usr/local/nodejs-npm') }
    it { is_expected.to create_link('/usr/local/bin/npm').with(to: '/usr/local/nodejs-npm/bin/npm-cli.js') }
    it { is_expected.to create_link('/usr/local/bin/npx').with(to: '/usr/local/nodejs-npm/bin/npx-cli.js') }
  end

  context 'removing source npm' do
    recipe do
      nodejs_npm_install 'npm' do
        install_method 'source'
        action :remove
      end
    end

    it 'leaves unrelated links in place' do
      allow(File).to receive(:symlink?).and_call_original
      allow(File).to receive(:symlink?).with('/usr/local/bin/npm').and_return(true)
      allow(File).to receive(:readlink).and_call_original
      allow(File).to receive(:readlink).with('/usr/local/bin/npm').and_return('/other/npm')
      is_expected.not_to delete_link('/usr/local/bin/npm')
    end
  end
end
