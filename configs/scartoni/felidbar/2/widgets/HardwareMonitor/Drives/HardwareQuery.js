// Windows Script Host has no JSON.stringify. ASCII escapes preserve labels across console code pages.
function quote(value) {
    return '"' + String(value == null ? "" : value).replace(/[\x00-\x1f"\\\x7f-\uffff]/g, function (c) {
        return "\\u" + ("000" + c.charCodeAt(0).toString(16)).slice(-4);
    }) + '"';
}

function query(provider, statement, visit) {
    var rows = new Enumerator(provider.ExecQuery(statement, "WQL", 48));
    for (; !rows.atEnd(); rows.moveNext())
        visit(rows.item());
}

function readAdapters() {
    var names = [];
    query(GetObject("winmgmts:root\\StandardCimv2"),
        "SELECT Name FROM MSFT_NetAdapter WHERE Hidden = FALSE AND InterfaceOperationalStatus = 1",
        function (adapter) { names.push(quote(adapter.Name)); });
    WScript.StdOut.WriteLine("[" + names.sort().join(",") + "]");
}

readAdapters();
