# frozen_string_literal: true

apt_update 'update' if platform_family?('debian')

nodejs_npm_install 'source npm' do
  install_method 'source'
  node_install_method 'package'
  npm_version '11.6.2'
  npm_checksum '585f95094ee5cb2788ee11d90f2a518a7c9ef6e083fa141d0b63ca3383675a20'
end
