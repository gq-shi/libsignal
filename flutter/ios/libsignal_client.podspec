Pod::Spec.new do |s|
  s.name             = 'libsignal_client'
  s.version          = '0.86.6'
  s.summary          = 'Flutter plugin for libsignal'
  s.description      = <<-DESC
A Flutter plugin that provides bindings to the Signal Protocol library.
                       DESC
  s.homepage         = 'https://github.com/signalapp/libsignal'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Signal Messenger' => 'support@signal.org' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.public_header_files = 'Classes/**/*.h'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'
  s.vendored_libraries = 'libsignal_ffi.a'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
