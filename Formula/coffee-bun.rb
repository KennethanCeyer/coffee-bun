class CoffeeBun < Formula
  desc "Cross-platform workstation setup, Tree TUI, and diagnostics CLI built in up"
  homepage "https://coffee-bun.uplang.dev"
  version "1.0.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-darwin-arm64.tar.gz"
      sha256 "72baf0503b2647a75778622e8599dd8ef5784663228b90f3754589762b71caea"
    end
    on_intel do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-darwin-x86_64.tar.gz"
      sha256 "6cb32af45f8b8c270b978233546bb443af128082ee4506f1805344efb6d9e83b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-linux-aarch64.tar.gz"
      sha256 "ad5f928ee5d723336e819a752acc20fceeaa95238639176a369c7126d906d298"
    end
    on_intel do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-linux-x86_64.tar.gz"
      sha256 "b95412e0b616185d151c2ed5fb52e0cb965071a123eebf3688a0c78cb5a97972"
    end
  end

  def install
    if File.exist?("bin/bun")
      bin.install "bin/bun"
    else
      bin.install "bun"
    end
    bin.install_symlink bin/"bun" => "coffee-bun"
  end

  test do
    assert_match "Coffee Bun v", shell_output("#{bin}/bun version --no-color")
    assert_match "Coffee Bun v", shell_output("#{bin}/coffee-bun version --no-color")
  end
end
