// Stand-in for choice.exe after Ctrl+C: it reports 0, which is neither the first nor the second key.
public class FakeChoice { public static int Main() { return 0; } }
