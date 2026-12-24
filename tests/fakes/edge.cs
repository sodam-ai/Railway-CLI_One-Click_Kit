// Stand-in for msedge.exe: writes the arguments it was given, then stays alive like a window would.
public class FakeEdge {
    public static void Main(string[] args) {
        System.IO.File.WriteAllText(System.Environment.GetEnvironmentVariable("FAKE_EDGE_LOG"), string.Join("\n", args), System.Text.Encoding.UTF8);
        System.Threading.Thread.Sleep(120000);
    }
}
