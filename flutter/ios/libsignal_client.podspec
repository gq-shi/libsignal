Pod::Spec.new do |s|
  s.name             = 'libsignal_client'
  s.version          = '0.86.6'
  s.summary          = 'Flutter plugin for libsignal'
  s.description      = <<-DESC
A Flutter plugin that provides bindings to the Signal Protocol library.
                       DESC
  s.homepage         = 'https://github.com/signalapp/libsignal'
  s.license          = { :type => 'AGPL-3.0' }
  s.author           = { 'Signal Messenger' => 'support@signal.org' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.public_header_files = 'Classes/**/*.h'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'
  
  # Automatically build the Rust library if it doesn't exist
  s.prepare_command = <<-CMD
    if [ ! -f "libsignal_ffi.a" ]; then
      echo "Building libsignal_ffi.a for iOS..."
      
      # Check if cargo is installed
      if ! command -v cargo &> /dev/null; then
        echo "Error: cargo not found. Please install Rust from https://rustup.rs"
        exit 1
      fi
      
      # Add iOS targets if not already installed
      echo "Ensuring iOS targets are installed..."
      rustup target add aarch64-apple-ios || true
      rustup target add x86_64-apple-ios || true
      
      cd .. && bash build_ios.sh
      
      # Copy the built library to the ios directory for CocoaPods
      if [ -f "bin/ios/libsignal_ffi.a" ]; then
        cp bin/ios/libsignal_ffi.a ios/
      fi
    else
      echo "libsignal_ffi.a already exists, skipping build"
    fi
  CMD
  
  s.vendored_libraries = 'libsignal_ffi.a'
  
  # Force load the static library to ensure all symbols are available
  s.frameworks = 'Security', 'Foundation'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 
    'DEFINES_MODULE' => 'YES', 
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386'
  }
  s.user_target_xcconfig = {
    'OTHER_LDFLAGS' => '-force_load "${PODS_ROOT}/../.symlinks/plugins/libsignal_client/ios/libsignal_ffi.a"'
  }
  s.swift_version = '5.0'
end
