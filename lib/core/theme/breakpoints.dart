/// Layout widths shared by every page.
class Breakpoints {
  /// From here (landscape phones and tablets) pages use two panes.
  static const double wide = 720;

  static bool isWide(double width) => width >= wide;
}
