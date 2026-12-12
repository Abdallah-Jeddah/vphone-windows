using System;
using System.Collections.Concurrent;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using System.Runtime.InteropServices;

namespace VPhone {
    // Registration and message dispatch stay on the shell's UI thread.
    public sealed class FullScreenHotKeys : System.Windows.Forms.IMessageFilter, IDisposable {
        [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
        [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr window, int id);
        [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
        const int F11Id = 0x5641, EscapeId = 0x5642;
        const uint NoRepeat = 0x4000;
        IntPtr shell, picture;
        bool f11Registered, escapeRegistered, fullScreen, disposed;
        public event EventHandler ToggleRequested;

        public FullScreenHotKeys() {
            System.Windows.Forms.Application.AddMessageFilter(this);
        }
        bool IsForeground() {
            IntPtr active = GetForegroundWindow();
            return shell != IntPtr.Zero && (active == shell || (picture != IntPtr.Zero && active == picture));
        }
        void Unregister() {
            if (f11Registered) { UnregisterHotKey(shell, F11Id); f11Registered = false; }
            if (escapeRegistered) { UnregisterHotKey(shell, EscapeId); escapeRegistered = false; }
        }
        public void Update(IntPtr window, IntPtr picture, bool fullScreen) {
            if (disposed) return;
            // The form may recreate its handle when its border changes.
            if (shell != window) { Unregister(); shell = window; }
            this.picture = picture; this.fullScreen = fullScreen;
            if (!IsForeground()) { Unregister(); return; }
            // Retry on later ticks if another application had a key registered.
            if (!f11Registered) f11Registered = RegisterHotKey(shell, F11Id, NoRepeat, 0x7A);
            if (fullScreen) {
                if (!escapeRegistered) escapeRegistered = RegisterHotKey(shell, EscapeId, NoRepeat, 0x1B);
            } else if (escapeRegistered) {
                UnregisterHotKey(shell, EscapeId); escapeRegistered = false;
            }
        }
        public bool PreFilterMessage(ref System.Windows.Forms.Message message) {
            if (disposed || message.Msg != 0x0312 || message.HWnd != shell) return false; // WM_HOTKEY
            int id = message.WParam.ToInt32();
            if (id != F11Id && id != EscapeId) return false;
            // A queued hot key can outlive a foreground or full-screen change.
            if (!IsForeground()) { Unregister(); return true; }
            if ((id == F11Id && f11Registered) || (id == EscapeId && escapeRegistered && fullScreen)) {
                EventHandler handler = ToggleRequested;
                if (handler != null) handler(this, EventArgs.Empty);
            }
            return true;
        }
        public void Dispose() {
            if (disposed) return;
            disposed = true;
            Unregister();
            System.Windows.Forms.Application.RemoveMessageFilter(this);
        }
    }

    // All connect/read/write/wait/close operations belong to background threads.
    public sealed class WindowControl : IDisposable {
        public readonly ConcurrentQueue<string> Replies = new ConcurrentQueue<string>();
        sealed class Request { public string Line; public int Generation; }
        readonly ConcurrentQueue<Request> outgoing = new ConcurrentQueue<Request>();
        volatile int generation;
        readonly AutoResetEvent wake = new AutoResetEvent(false);
        readonly int port;
        volatile bool stopped, connected;
        public WindowControl(int port) {
            this.port = port;
            new Thread(Run) { IsBackground = true, Name = "vphone control" }.Start();
        }
        public bool Send(string line, int expectedGeneration) {
            if (!connected || stopped || generation != expectedGeneration || line.IndexOfAny(new char[] {'\r', '\n'}) >= 0) return false;
            outgoing.Enqueue(new Request { Line = line, Generation = expectedGeneration }); wake.Set(); return true;
        }
        public void Dispose() { if (stopped) return; stopped = true; wake.Set(); } // Never join on the UI thread.
        void Run() {
            while (!stopped) {
                using (var client = new TcpClient()) {
                    Thread reader = null;
                    try {
                        client.Connect(IPAddress.Loopback, port);
                        client.NoDelay = true;
                        var stream = client.GetStream(); stream.WriteTimeout = 1000;
                        generation++; connected = true; Replies.Enqueue("connected " + generation);
                        reader = new Thread(() => {
                            try {
                                // Bound incoming lines; decode UTF-8 only once a full line arrives.
                                var bytes = new System.Collections.Generic.List<byte>();
                                while (!stopped) {
                                    int b = stream.ReadByte();
                                    if (b < 0) break;
                                    if (b == 10) {
                                        Replies.Enqueue(Encoding.UTF8.GetString(bytes.ToArray()).TrimEnd('\r'));
                                        bytes.Clear();
                                    } else { bytes.Add((byte)b); if (bytes.Count > 65536) break; }
                                }
                            } catch { } finally { connected = false; wake.Set(); }
                        }) { IsBackground = true, Name = "vphone control reader" };
                        reader.Start();
                        while (!stopped && connected) {
                            Request request;
                            while (connected && outgoing.TryDequeue(out request)) {
                                if (request.Generation != generation) continue;
                                byte[] bytes = Encoding.UTF8.GetBytes(request.Line + "\n");
                                stream.Write(bytes, 0, bytes.Length);
                            }
                            wake.WaitOne(100);
                        }
                    } catch { } finally {
                        connected = false; client.Close();
                        if (reader != null) reader.Join();
                        Request ignored; while (outgoing.TryDequeue(out ignored)) { }
                        Replies.Enqueue("disconnected");
                    }
                }
                if (!stopped) wake.WaitOne(500);
            }
            wake.Dispose();
        }
    }
}
