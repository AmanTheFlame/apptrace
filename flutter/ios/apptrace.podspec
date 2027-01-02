Pod::Spec.new do |s|
  s.name             = 'apptrace'
  s.version          = '0.0.1'
  s.summary          = 'AppTrace KMP Inspector Flutter Plugin'
  s.homepage         = 'https://github.com/AmanTheFlame/apptrace'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Amanullah Sarker' => 'amanullahsarker.engineer@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '16.0'
  s.swift_version    = '5.9'
end
