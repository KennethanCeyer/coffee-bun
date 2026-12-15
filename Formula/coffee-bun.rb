class CoffeeBun < Formula
  desc "Cross-platform workstation setup, Tree TUI, and diagnostics CLI built in up"
  homepage "https://coffee-bun.uplang.dev"
  version "1.0.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-darwin-arm64.tar.gz"
      sha256 "29e3d8525fc8256af69d072c347bdeca98826370a078ed30fd861a3b203a2385"
    end
    on_intel do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-darwin-x86_64.tar.gz"
      sha256 "4217177a84d015fb53ec07cee2ecc31d5620738b6f68f61280a9cbd27aaa8e66"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-linux-aarch64.tar.gz"
      sha256 "f5a8bb359397d328e406be601c66e37592ab85c10f987748e5f84f7b84ee4ef3"
    end
    on_intel do
      url "https://github.com/KennethanCeyer/coffee-bun/releases/download/v1.0.0/coffee-bun-v1.0.0-linux-x86_64.tar.gz"
      sha256 "d66f90554d01401afdb236b6bc48642c5784e28ef4110e24b549387ac0cc05f9"
    end
  end

  def install
    bin.install "bin/bun"
    bin.install_symlink bin/"bun" => "coffee-bun"
  end

  test do
    assert_match "Coffee Bun v", shell_output("#{bin}/bun version --no-color")
    assert_match "Coffee Bun v", shell_output("#{bin}/coffee-bun version --no-color")
  end
end
