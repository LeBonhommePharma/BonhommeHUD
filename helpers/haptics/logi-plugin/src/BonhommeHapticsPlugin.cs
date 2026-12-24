// BonhommeHaptics: a Logi Options+ plugin (Logi Actions SDK, C#) that turns one-line messages from this Mac into
// haptic events on the MX Master 4. PROTOTYPE, 14 Dec 2026: not yet built or run (see ../README.md).
//
// It listens on 127.0.0.1:47474 (UDP) for "bhud:<event>", sent by ../bonhomme_haptics.py, and raises the plugin event
// "bhud_<event>". The waveform each event plays is in package/events/extra/eventMapping.yaml, so it can be changed
// without touching this file. Only the six names below are accepted; anything else, or anything not from this Mac,
// is dropped. It sends nothing to any game and takes no input from the mouse.
//
// Build: generate a plugin project named BonhommeHaptics with Logitech's LogiPluginTool, then replace the generated
// plugin class with this file and copy package/ over the generated package/ (../README.md, "The Logi plugin").
// PluginLog and PluginResources are the helper classes the generator writes.
namespace Loupedeck.BonhommeHapticsPlugin
{
    using System;
    using System.Net;
    using System.Net.Sockets;
    using System.Text;
    using System.Threading;

    public class BonhommeHapticsPlugin : Plugin
    {
        public const Int32 Port = 47474;
        private static readonly String[] Names = { "enemy", "friend", "ui", "ally", "proc", "test" };

        private UdpClient _udp;
        private Thread _thread;
        private volatile Boolean _running;

        // a plugin that talks to no application of its own
        public override Boolean UsesApplicationApiOnly => true;
        public override Boolean HasNoApplication => true;

        public BonhommeHapticsPlugin()
        {
            PluginLog.Init(this.Log);
            PluginResources.Init(this.Assembly);
        }

        public override void Load()
        {
            // the six events are declared in package/events/DefaultEventSource.yaml
            try
            {
                this._udp = new UdpClient(new IPEndPoint(IPAddress.Loopback, Port));
            }
            catch (SocketException ex)
            {
                PluginLog.Error(ex, $"BonhommeHaptics: port {Port} on 127.0.0.1 is taken; no haptics until it is free");
                return;
            }
            this._running = true;
            this._thread = new Thread(this.Listen) { IsBackground = true, Name = "BonhommeHaptics" };
            this._thread.Start();
            PluginLog.Info($"BonhommeHaptics: listening on 127.0.0.1:{Port}");
        }

        public override void Unload()
        {
            this._running = false;
            this._udp?.Close();
            this._udp = null;
        }

        private void Listen()
        {
            var from = new IPEndPoint(IPAddress.Loopback, 0);
            while (this._running)
            {
                try
                {
                    var data = this._udp.Receive(ref from);
                    if (!IPAddress.IsLoopback(from.Address) || data.Length > 32)
                    {
                        continue;
                    }
                    var text = Encoding.ASCII.GetString(data).Trim();
                    if (!text.StartsWith("bhud:", StringComparison.Ordinal))
                    {
                        continue;
                    }
                    var name = text.Substring(5);
                    if (Array.IndexOf(Names, name) < 0)
                    {
                        continue;
                    }
                    this.PluginEvents.RaiseEvent("bhud_" + name);
                }
                catch (ObjectDisposedException)
                {
                    break;                                   // Unload closed the socket
                }
                catch (SocketException) when (!this._running)
                {
                    break;
                }
                catch (Exception ex)
                {
                    PluginLog.Warning(ex, "BonhommeHaptics: one message dropped");
                }
            }
        }
    }
}
