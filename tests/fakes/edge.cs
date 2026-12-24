// Stand-in for msedge.exe: writes the arguments it was given, asks the server once like a loaded page
// would (unless FAKE_EDGE_MUTE is set), then stays alive like a window would.
public class FakeEdge {
    public static void Main(string[] args) {
        System.IO.File.WriteAllText(System.Environment.GetEnvironmentVariable("FAKE_EDGE_LOG"), string.Join("\n", args), System.Text.Encoding.UTF8);
        var url = System.Text.RegularExpressions.Regex.Match(string.Join(" ", args), "--app=http://127\\.0\\.0\\.1:(\\d+)/\\?k=([0-9a-f]+)");
        if (url.Success && System.Environment.GetEnvironmentVariable("FAKE_EDGE_MUTE") == null) {
            var client = new System.Net.WebClient { Proxy = null };
            try { client.DownloadString("http://127.0.0.1:" + url.Groups[1].Value + "/api/ping?k=" + url.Groups[2].Value); }
            catch (System.Net.WebException) { }
        }
        System.Threading.Thread.Sleep(120000);
    }
}
