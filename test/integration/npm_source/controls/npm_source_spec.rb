# frozen_string_literal: true

control 'nodejs-npm-source-01' do
  impact 1.0
  title 'Source npm commands are available'

  describe command('node -v') do
    its('exit_status') { should eq 0 }
  end

  describe command('/usr/local/bin/npm -v') do
    its('stdout') { should match /^11\.6\.2$/ }
    its('exit_status') { should eq 0 }
  end

  describe command('npx -v') do
    its('exit_status') { should eq 0 }
  end

  describe file('/usr/local/bin/npm') do
    it { should exist }
  end

  describe file('/usr/local/bin/npx') do
    it { should exist }
  end
end
