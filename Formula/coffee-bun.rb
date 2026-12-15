class CoffeeBun < Formula
  desc "Cross-platform workstation setup, Tree TUI, and diagnostics CLI built in up"
  homepage "https://coffee-bun.uplang.dev"
  url "https://github.com/KennethanCeyer/coffee-bun/archive/refs/tags/v1.0.0.tar.gz"
  license "MIT"
  head "https://github.com/KennethanCeyer/coffee-bun.git", branch: "main"

  depends_on "KennethanCeyer/up/up" => :build

  def install
    system "up", "build", "-O2", "-o", bin/"bun", "src/main.up"
    bin.install_symlink bin/"bun" => "coffee-bun"
  end

  test do
    assert_match "Coffee Bun v", shell_output("#{bin}/bun version")
    assert_match "Coffee Bun v", shell_output("#{bin}/coffee-bun version")
  end
end
