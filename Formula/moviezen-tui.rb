# MovieZen-TUI formula. The version and the SHA-256 digests below are rewritten
# by .github/workflows/manifests.yml every time a MovieZen release is published;
# they stay empty until the first MovieZen release exists.
class MoviezenTui < Formula
  VERSION = "0.3.0"
  MACOS_SHA256 = "83edeff5557db4ab483cc59e0749b427ffe38ff06edd2520a27af6d00a4b9584"
  LINUX_X64_SHA256 = "37e323fe4ef4afda9230a0fb12ee027c0419ec297ee108e3e8510f58f2bf6074"
  LINUX_ARM64_SHA256 = "4e64239a0e8fd545911b495df2de57e7ea92f5bf0f299716cad6515cc3e36dc4"

  desc "Stream movies, shows, anime, and live TV from your terminal"
  homepage "https://github.com/sufiyan-sabeel/MovieZen-TUI"
  version VERSION
  license any_of: ["MIT", "Apache-2.0"]

  on_macos do
    url "https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/download/v#{VERSION}/MovieZen_macOS_Universal.tar.gz"
    sha256 MACOS_SHA256
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/download/v#{VERSION}/MovieZen_Linux_arm64.tar.gz"
      sha256 LINUX_ARM64_SHA256
    else
      url "https://github.com/sufiyan-sabeel/MovieZen-TUI/releases/download/v#{VERSION}/MovieZen_Linux_x64.tar.gz"
      sha256 LINUX_X64_SHA256
    end
  end

  def install
    bin.install "moviezen"
    bin.install_symlink "moviezen" => "moviezen-tui"
  end

  test do
    system "#{bin}/moviezen", "--version"
  end
end
