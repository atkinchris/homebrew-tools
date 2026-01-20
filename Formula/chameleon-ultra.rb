# typed: false
# frozen_string_literal: true

class ChameleonUltra < Formula
  desc "Official CLI for the Chameleon Ultra RFID device"
  homepage "https://github.com/RfidResearchGroup/ChameleonUltra"
  # For stable releases, use a specific tag:
  # url "https://github.com/RfidResearchGroup/ChameleonUltra/archive/refs/tags/v2.0.0.tar.gz"
  # sha256 "..."
  # For development, use main branch:
  url "https://github.com/RfidResearchGroup/ChameleonUltra/archive/refs/heads/main.tar.gz"
  version "2.0.0"
  license "GPL-3.0-or-later"
  head "https://github.com/RfidResearchGroup/ChameleonUltra.git", branch: "main"

  depends_on "cmake" => :build
  depends_on "python@3.12"
  depends_on "openssl@3"

  def install
    # Patch CMakeLists.txt to find OpenSSL on macOS
    # Use sed to add find_package(OpenSSL) call early in the file
    system "sed", "-i", "", "s|project (mifare C)|project (mifare C)\\n\\n# Find OpenSSL for all platforms (required for mfulc_des_brute)\\nfind_package(OpenSSL REQUIRED)|", "software/src/CMakeLists.txt"
    # Build C components
    # Ensure the output directory exists
    bin_output_dir = buildpath/"software/script/bin"
    bin_output_dir.mkpath
    
    # Set OpenSSL paths for CMake
    openssl = Formula["openssl@3"]
    openssl_prefix = openssl.opt_prefix
    
    build_dir = buildpath/"software/src/build"
    cd "software/src" do
      mkdir "build" do
        # Set environment variables to help CMake find OpenSSL
        ENV["OPENSSL_ROOT_DIR"] = openssl_prefix.to_s
        system "cmake", "-DCMAKE_BUILD_TYPE=Release", 
               "-DCMAKE_RUNTIME_OUTPUT_DIRECTORY=#{bin_output_dir}",
               "-DCMAKE_PREFIX_PATH=#{openssl_prefix}",
               "-DOPENSSL_ROOT_DIR=#{openssl_prefix}",
               ".."
        # Build all targets explicitly
        system "cmake", "--build", ".", "--target", "all"
      end
    end
    
    # Collect binaries from both the build directory and the output directory
    # CMake might place them in either location depending on configuration
    [build_dir, bin_output_dir].each do |source_dir|
      next unless source_dir&.exist?
      Dir.glob("#{source_dir}/*").each do |exe_path|
        next unless File.file?(exe_path) && File.executable?(exe_path)
        exe_name = File.basename(exe_path)
        # Copy all executables to the output directory
        bin_output_dir.install exe_path => exe_name unless (bin_output_dir/exe_name).exist?
      end
    end

    # Install Python package and dependencies using a virtual environment
    python3 = Formula["python@3.12"].opt_bin/"python3.12"
    venv = libexec/"venv"
    system python3, "-m", "venv", venv
    venv_python = venv/"bin/python"
    venv_pip = venv/"bin/pip"
    
    # Upgrade pip (use --quiet to reduce output)
    system venv_pip, "install", "--quiet", "--upgrade", "pip", "setuptools", "wheel"
    
    # Install Python dependencies
    system venv_pip, "install", "--quiet", "colorama==0.4.6", "prompt-toolkit==3.0.39", "pyserial==3.5"

    # Install the Python scripts
    (libexec/"script").install Dir["software/script/*.py"]
    if Dir.exist?("software/script/tests")
      (libexec/"script/tests").install Dir["software/script/tests/*"]
    end

    # Install C binaries to libexec/script/bin (next to the Python scripts)
    # This is where the scripts expect to find them (default_cwd = Path(__file__).with_name("bin"))
    script_bin_dir = libexec/"script/bin"
    script_bin_dir.mkpath
    
    # Copy all binaries from build output directory
    if bin_output_dir.exist?
      cd bin_output_dir do
        Dir.glob("*").each do |exe|
          next if File.directory?(exe)
          script_bin_dir.install exe if File.executable?(exe)
        end
      end
    end

    # Create wrapper script
    (bin/"chameleon-ultra").write <<~EOS
      #!/bin/bash
      SCRIPT_DIR="#{libexec}/script"
      cd "$SCRIPT_DIR"
      exec "#{venv_python}" "#{libexec}/script/chameleon_cli_main.py" "$@"
    EOS
    chmod 0755, bin/"chameleon-ultra"
  end

  test do
    # Test that the CLI can at least start
    # Note: The CLI may not have a --help flag, so we just check it exists
    assert_predicate bin/"chameleon-ultra", :exist?
  end
end
