Pod::Spec.new do |s|
  s.name             = 'libsignal_client'
  s.version          = '0.1.0'
  s.summary          = 'Signal Protocol FFI bindings for Flutter'
  s.description      = <<-DESC
Flutter plugin for Signal Protocol using FFI bindings to libsignal Rust library.
                       DESC
  s.homepage         = 'https://github.com/signalapp/libsignal'
  s.license          = { :type => 'AGPL-3.0' }
  s.author           = { 'Signal' => 'support@signal.org' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.platform         = :osx, '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version    = '5.0'
  
  # Automatically build the Rust library if it doesn't exist
  s.prepare_command = <<-CMD
    if [ ! -f "../bin/macos/libsignal_ffi.dylib" ]; then
      echo "Building libsignal_ffi.dylib for macOS..."
      cd .. && bash build_ffi.sh
    else
      echo "libsignal_ffi.dylib already exists, skipping build"
    fi
  CMD
  
  # Link the pre-built dylib
  s.vendored_libraries = '../bin/macos/libsignal_ffi.dylib'
  
  # Ensure the dylib is copied to the app bundle
  s.preserve_paths = '../bin/macos/libsignal_ffi.dylib'
end
