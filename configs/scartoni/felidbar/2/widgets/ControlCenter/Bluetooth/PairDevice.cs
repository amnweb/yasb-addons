using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Windows.Devices.Bluetooth;
using Windows.Devices.Enumeration;
using Windows.Foundation;
using Windows.Security.Credentials;

public static class YasbBluetoothPairing
{
    private const string AddressProperty = "System.Devices.Aep.DeviceAddress";

    public static void Run(string address)
    {
        try
        {
            var status = Task.Run(() => Pair(address)).GetAwaiter().GetResult();
            Send(new { type = "result", status });
        }
        catch (TimeoutException)
        {
            Send(new { type = "result", status = "TimedOut" });
        }
    }

    private static void Send(object message)
    {
        Console.WriteLine(new JavaScriptSerializer().Serialize(message));
        Console.Out.Flush();
    }

    private static async Task<T> Complete<T>(IAsyncOperation<T> operation, int seconds)
    {
        var result = new TaskCompletionSource<T>();
        operation.Completed = (source, status) =>
        {
            try { result.TrySetResult(source.GetResults()); }
            catch (Exception error) { result.TrySetException(error); }
        };
        if (await Task.WhenAny(result.Task, Task.Delay(TimeSpan.FromSeconds(seconds))) != result.Task)
        {
            operation.Cancel();
            throw new TimeoutException();
        }
        return await result.Task;
    }

    private static string Normalize(string address)
    {
        return address.Replace(":", "").Replace("-", "").ToUpperInvariant();
    }

    private static async Task<DeviceInformationPairing> FindPairing(string address)
    {
        // An address-only BluetoothDevice can represent a non-existent classic endpoint.
        // Resolve the association endpoint first so Bluetooth LE uses its actual transport.
        var selectors = new[] {
            BluetoothDevice.GetDeviceSelectorFromPairingState(false),
            BluetoothDevice.GetDeviceSelectorFromPairingState(true),
            BluetoothLEDevice.GetDeviceSelectorFromPairingState(false),
            BluetoothLEDevice.GetDeviceSelectorFromPairingState(true)
        };
        var selector = String.Join(" OR ", selectors.Select(value => "(" + value + ")"));
        var devices = await Complete(DeviceInformation.FindAllAsync(selector,
            new[] { AddressProperty }, DeviceInformationKind.AssociationEndpoint), 30);
        return devices.Where(device => device.Properties.ContainsKey(AddressProperty)
            && device.Properties[AddressProperty] is string
            && Normalize((string)device.Properties[AddressProperty]) == address)
            .Select(device => device.Pairing).OrderByDescending(pairing => pairing.IsPaired)
            .FirstOrDefault(pairing => pairing.IsPaired || pairing.CanPair);
    }

    private static async Task<string> Pair(string address)
    {
        var device = await FindPairing(Normalize(address));
        if (device == null)
            return "NotFound";
        if (device.IsPaired)
            return "AlreadyPaired";

        var custom = device.Custom;
        custom.PairingRequested += RespondToPairing;
        try
        {
            var kinds = DevicePairingKinds.ConfirmOnly | DevicePairingKinds.DisplayPin
                | DevicePairingKinds.ProvidePin | DevicePairingKinds.ConfirmPinMatch
                | DevicePairingKinds.ProvidePasswordCredential;
            var result = await Complete(custom.PairAsync(kinds), 105);
            return result.Status.ToString();
        }
        finally
        {
            custom.PairingRequested -= RespondToPairing;
        }
    }

    private sealed class Reply
    {
        public bool accept { get; set; }
        public string pin { get; set; }
        public string user { get; set; }
        public string password { get; set; }
    }

    private static async void RespondToPairing(DeviceInformationCustomPairing sender, DevicePairingRequestedEventArgs request)
    {
        var deferral = request.GetDeferral();
        try
        {
            var kind = request.PairingKind;
            var pin = kind == DevicePairingKinds.DisplayPin || kind == DevicePairingKinds.ConfirmPinMatch
                ? request.Pin : "";
            Reply reply = await ReadReply(kind.ToString(), pin);
            if (reply == null || !reply.accept)
                return;

            switch (kind)
            {
                case DevicePairingKinds.ProvidePin:
                    if (!String.IsNullOrEmpty(reply.pin))
                        request.Accept(reply.pin);
                    break;
                case DevicePairingKinds.ProvidePasswordCredential:
                    if (!String.IsNullOrEmpty(reply.user) && !String.IsNullOrEmpty(reply.password))
                        request.AcceptWithPasswordCredential(new PasswordCredential("Bluetooth", reply.user, reply.password));
                    break;
                case DevicePairingKinds.ConfirmOnly:
                case DevicePairingKinds.DisplayPin:
                case DevicePairingKinds.ConfirmPinMatch:
                    request.Accept();
                    break;
            }
        }
        catch (Exception error)
        {
            // Report the API failure without logging credentials or the request body.
            Console.Error.WriteLine("Pairing request error: " + error.GetType().Name);
        }
        finally
        {
            deferral.Complete();
        }
    }

    private static HttpListener Listen(out int port)
    {
        for (int attempt = 0; attempt < 5; ++attempt)
        {
            var socket = new TcpListener(IPAddress.Loopback, 0);
            socket.Start();
            port = ((IPEndPoint)socket.LocalEndpoint).Port;
            socket.Stop();

            var listener = new HttpListener();
            listener.Prefixes.Add("http://127.0.0.1:" + port + "/");
            try { listener.Start(); return listener; }
            catch (HttpListenerException) { listener.Close(); }
        }
        throw new InvalidOperationException("Could not open the local pairing response channel.");
    }

    private static async Task<Reply> ReadReply(string kind, string pin)
    {
        int port;
        using (var listener = Listen(out port))
        {
            // Each challenge gets a one-use secret; answers never go on disk or the command line.
            string token = Guid.NewGuid().ToString("N");
            Send(new { type = "prompt", kind, pin, port, token });
            var deadline = Task.Delay(TimeSpan.FromSeconds(55));
            while (!deadline.IsCompleted)
            {
                var next = listener.GetContextAsync();
                if (await Task.WhenAny(next, deadline) != next)
                    return null;
                var context = await next;
                try
                {
                    var request = context.Request;
                    if (request.HttpMethod != "POST" || request.Url.AbsolutePath != "/"
                        || request.Headers["X-Pairing-Token"] != token || !IPAddress.IsLoopback(request.RemoteEndPoint.Address))
                    {
                        context.Response.StatusCode = 403;
                        continue;
                    }
                    if (request.ContentLength64 < 1 || request.ContentLength64 > 8192)
                    {
                        context.Response.StatusCode = 400;
                        continue;
                    }
                    using (var reader = new StreamReader(request.InputStream, Encoding.UTF8))
                    {
                        var read = reader.ReadToEndAsync();
                        if (await Task.WhenAny(read, deadline) != read)
                            return null;
                        var reply = new JavaScriptSerializer().Deserialize<Reply>(await read);
                        if (reply == null)
                        {
                            context.Response.StatusCode = 400;
                            continue;
                        }
                        context.Response.ContentLength64 = 0;
                        Send(new { type = "ack", token });
                        return reply;
                    }
                }
                finally
                {
                    try { context.Response.Close(); }
                    catch (HttpListenerException) { }
                }
            }
            return null;
        }
    }
}
