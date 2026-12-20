$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class GpuCapacity {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct Description {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)]
        public string Name;
        public uint Vendor, Device, Subsystem, Revision;
        public UIntPtr Video, System, Shared;
        public long Luid;
    }
    // Skip the unused IDXGIObject methods and IDXGIAdapter.EnumOutputs.
    [ComImport, Guid("770aae78-f26f-4dba-a829-253c83d1b387"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Factory {
        void SetPrivateData(); void SetPrivateDataInterface(); void GetPrivateData(); void GetParent();
        [PreserveSig] int EnumAdapters(uint index, out Adapter adapter);
    }
    [ComImport, Guid("2411e7e1-12ac-4ccf-bd14-9798e8534dc0"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface Adapter {
        void SetPrivateData(); void SetPrivateDataInterface(); void GetPrivateData(); void GetParent();
        void EnumOutputs();
        void GetDesc(out Description description);
    }
    [DllImport("dxgi.dll", PreserveSig = false)]
    static extern void CreateDXGIFactory1(ref Guid iid, out Factory factory);
    public static Description Read(string[] counters) {
        Guid iid = typeof(Factory).GUID;
        Factory factory;
        CreateDXGIFactory1(ref iid, out factory);
        try {
            Description result = new Description();
            for (uint i = 0; ; i++) {
                Adapter adapter;
                int hr = factory.EnumAdapters(i, out adapter);
                if (hr == unchecked((int)0x887A0002)) return result;
                Marshal.ThrowExceptionForHR(hr);
                try {
                    Description d;
                    adapter.GetDesc(out d);
                    string prefix = String.Format("luid_0x{0:x8}_0x{1:x8}_", d.Luid >> 32, d.Luid & 0xffffffffL);
                    if (d.Vendor == 0x1414 || !Array.Exists(counters, n => n.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))) continue;
                    if (result.Name != null || d.Vendor != 0x10de) return new Description();
                    result = d;
                } finally { Marshal.ReleaseComObject(adapter); }
            }
        } finally { Marshal.ReleaseComObject(factory); }
    }
}
'@
$adapters = @(Get-CimInstance Win32_PerfRawData_GPUPerformanceCounters_GPUAdapterMemory -Property Name | Select-Object -ExpandProperty Name)
$gpu = [GpuCapacity]::Read($adapters)
@{ name = $gpu.Name; mem_shared_total = $gpu.Shared.ToUInt64() } | ConvertTo-Json -Compress
