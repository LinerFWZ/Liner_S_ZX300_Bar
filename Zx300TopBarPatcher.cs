using System;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
public static class Zx300TopBarPatcher {
    public const int OFF_HEADER  = 0x5EFF13; public const int CAP_HEADER  = 733;
    public const int OFF_VOLAREA = 0x5FEFD6; public const int CAP_VOLAREA = 2204;
    public const int OFF_STATUS  = 0x5E7B36; public const int CAP_STATUS  = 2444;
    public const int OFF_SCRUB   = 0x5EDCCC; public const int CAP_SCRUB   = 2416;
    public const int OFF_ABSCRUB = 0x68706F; public const int CAP_ABSCRUB = 1865;
    private const string STYLE_MARKER_OFF = "readonly property bool showBar:false";
    private const string STYLE_MARKER_ON  = "readonly property bool showBar:true";
    private const string TRACK_MARKER_ON  = "readonly property bool centerTrack:true";
    private const string TRACK_MARKER_OFF = "readonly property bool centerTrack:false";
    public static string Sha256Hex(byte[] data) {
        using (SHA256 sha = SHA256.Create()) {
            return BitConverter.ToString(sha.ComputeHash(data)).Replace("-", "").ToLowerInvariant();
        }
    }
    public static int ReadBE32(byte[] buf, int off) {
        return (buf[off] << 24) | (buf[off + 1] << 16) | (buf[off + 2] << 8) | buf[off + 3];
    }
    private static void WriteBE32(byte[] buf, int off, uint val) {
        buf[off]     = (byte)((val >> 24) & 0xFF);
        buf[off + 1] = (byte)((val >> 16) & 0xFF);
        buf[off + 2] = (byte)((val >> 8) & 0xFF);
        buf[off + 3] = (byte)(val & 0xFF);
    }
    private static uint Adler32(byte[] data) {
        uint a = 1, b = 0;
        int i = 0;
        while (i < data.Length) {
            int n = Math.Min(5550, data.Length - i);
            for (int j = 0; j < n; j++) { a += data[i++]; b += a; }
            a %= 65521; b %= 65521;
        }
        return (b << 16) | a;
    }
    public static byte[] QCompress(byte[] rawUtf8) {
        byte[] deflated;
        using (MemoryStream ms = new MemoryStream()) {
            using (DeflateStream df = new DeflateStream(ms, CompressionMode.Compress, true)) {
                df.Write(rawUtf8, 0, rawUtf8.Length);
            }
            deflated = ms.ToArray();
        }
        byte[] outBuf = new byte[4 + 2 + deflated.Length + 4];
        WriteBE32(outBuf, 0, (uint)rawUtf8.Length);
        outBuf[4] = 0x78;
        outBuf[5] = 0x9C;
        Buffer.BlockCopy(deflated, 0, outBuf, 6, deflated.Length);
        WriteBE32(outBuf, 6 + deflated.Length, Adler32(rawUtf8));
        return outBuf;
    }
    public static byte[] QUncompressVerify(byte[] slotPayload) {
        int uLen = ReadBE32(slotPayload, 0);
        if (uLen <= 0 || uLen > 524288)
            throw new Exception("Invalid uncompressed size in zlib slot");
        if (slotPayload[4] != 0x78 || (((slotPayload[4] << 8) | slotPayload[5]) % 31) != 0)
            throw new Exception("Invalid zlib header in verify");
        byte[] outBuf = new byte[uLen];
        using (MemoryStream ms = new MemoryStream(slotPayload, 6, slotPayload.Length - 10, false))
        using (DeflateStream df = new DeflateStream(ms, CompressionMode.Decompress)) {
            int got = 0;
            while (got < uLen) {
                int r = df.Read(outBuf, got, uLen - got);
                if (r <= 0) break;
                got += r;
            }
            if (got != uLen) throw new Exception("Decompressed size mismatch");
        }
        uint expAdler = (uint)ReadBE32(slotPayload, slotPayload.Length - 4);
        if (expAdler != Adler32(outBuf)) throw new Exception("Adler32 checksum mismatch");
        return outBuf;
    }
    public static bool IsElfBinary(byte[] app) {
        return app != null && app.Length >= (OFF_ABSCRUB + 4 + CAP_ABSCRUB) &&
               app[0] == 0x7F && app[1] == 0x45 && app[2] == 0x4C && app[3] == 0x46;
    }
    private static bool VerifyZeroPadding(byte[] app, int off, int cap, int payloadLen) {
        int start = off + 4 + payloadLen;
        int end   = off + 4 + cap;
        for (int i = start; i < end; i++) {
            if (app[i] != 0) return false;
        }
        return true;
    }
    private static bool VerifyZlibSlot(byte[] app, int off, int cap, string tokenA, string tokenB) {
        if (app == null || off < 0 || off + 4 + cap > app.Length) return false;
        int len = ReadBE32(app, off);
        if (len < 14 || len > cap) return false;
        if (!VerifyZeroPadding(app, off, cap, len)) return false;
        try {
            byte[] slice = new byte[len];
            Buffer.BlockCopy(app, off + 4, slice, 0, len);
            byte[] raw = QUncompressVerify(slice);
            string txt = Encoding.UTF8.GetString(raw);
            return txt.IndexOf("import QtQuick", StringComparison.Ordinal) >= 0 &&
                   txt.IndexOf(tokenA, StringComparison.Ordinal) >= 0 &&
                   txt.IndexOf(tokenB, StringComparison.Ordinal) >= 0;
        } catch {
            return false;
        }
    }
    private static bool VerifyRawSlot(byte[] app, int off, int cap, string tokenA, string tokenB) {
        if (app == null || off < 0 || off + 4 + cap > app.Length) return false;
        int len = ReadBE32(app, off);
        if (len < 32 || len > cap) return false;
        if (!VerifyZeroPadding(app, off, cap, len)) return false;
        try {
            string txt = Encoding.UTF8.GetString(app, off + 4, len);
            return txt.IndexOf("import QtQuick", StringComparison.Ordinal) >= 0 &&
                   txt.IndexOf(tokenA, StringComparison.Ordinal) >= 0 &&
                   txt.IndexOf(tokenB, StringComparison.Ordinal) >= 0;
        } catch {
            return false;
        }
    }
    public static bool HasValidWalkmanSlots(byte[] app) {
        if (!IsElfBinary(app)) return false;
        return VerifyZlibSlot(app, OFF_HEADER,  CAP_HEADER,  "useVolumeArea",     "statusBarClicked") &&
               VerifyZlibSlot(app, OFF_VOLAREA, CAP_VOLAREA, "soundQualityText",  "volumeBarClicked") &&
               VerifyRawSlot( app, OFF_STATUS,  CAP_STATUS,  "stateIconList",     "statusBarClicked") &&
               VerifyZlibSlot(app, OFF_SCRUB,   CAP_SCRUB,   "totalPlayTrackNum", "currentryPlayTrackNum") &&
               VerifyZlibSlot(app, OFF_ABSCRUB, CAP_ABSCRUB, "aPointValue",       "bPointValue");
    }
    public static bool IsStockUnpatched(byte[] app) {
        if (!IsElfBinary(app)) return false;
        bool lengthsMatchStock =
            ReadBE32(app, OFF_HEADER)  == CAP_HEADER  &&
            ReadBE32(app, OFF_VOLAREA) == CAP_VOLAREA &&
            ReadBE32(app, OFF_STATUS)  == CAP_STATUS  &&
            ReadBE32(app, OFF_SCRUB)   == CAP_SCRUB   &&
            ReadBE32(app, OFF_ABSCRUB) == CAP_ABSCRUB;
        return lengthsMatchStock && HasValidWalkmanSlots(app);
    }
    public static bool IsCompatiblePatched(byte[] app) {
        return !IsStockUnpatched(app) && HasValidWalkmanSlots(app);
    }
    public static bool IsScrubSlotsStock(byte[] app) {
        return IsElfBinary(app) &&
               ReadBE32(app, OFF_SCRUB)   == CAP_SCRUB &&
               ReadBE32(app, OFF_ABSCRUB) == CAP_ABSCRUB;
    }
    public static string ApplyStyleFlag(string qmlTemplate, bool showVolBar) {
        if (qmlTemplate.IndexOf(STYLE_MARKER_OFF, StringComparison.Ordinal) < 0)
            throw new Exception("Missing showBar marker in QML template.");
        return showVolBar ? qmlTemplate.Replace(STYLE_MARKER_OFF, STYLE_MARKER_ON) : qmlTemplate;
    }
    public static string ApplyTrackFlag(string qmlTemplate, bool centerTrack) {
        if (qmlTemplate.IndexOf(TRACK_MARKER_ON, StringComparison.Ordinal) < 0)
            throw new Exception("Missing centerTrack marker in scrub QML template.");
        return centerTrack ? qmlTemplate : qmlTemplate.Replace(TRACK_MARKER_ON, TRACK_MARKER_OFF);
    }
    private static byte[] CompressAndVerifyQml(string qmlText, string label, int cap, bool isZh) {
        UTF8Encoding utf8Strict = new UTF8Encoding(false, true);
        byte[] raw = utf8Strict.GetBytes(qmlText.Replace("\r\n", "\n").Trim() + "\n");
        byte[] z   = QCompress(raw);
        if (utf8Strict.GetString(QUncompressVerify(z)) != utf8Strict.GetString(raw)) {
            throw new Exception(isZh ? (label + " Zlib \u91CD\u538B\u7F29\u6821\u9A8C\u5931\u8D25") : (label + " zlib round-trip check failed"));
        }
        if (z.Length > cap) {
            throw new Exception(string.Format("{0} ({1}B) > {2}B", label, z.Length, cap));
        }
        return z;
    }
    public static string VerifySlotsOnly(string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, int topBarMode, bool centerTrack, bool isZh) {
        UTF8Encoding utf8Strict = new UTF8Encoding(false, true);
        string unit = isZh ? "\u5B57\u8282" : "Bytes";
        StringBuilder rep = new StringBuilder();
        if (topBarMode > 0) {
            bool showVolBar = (topBarMode == 2);
            byte[] zHeader  = CompressAndVerifyQml(ApplyStyleFlag(qmlHeader, showVolBar),  "HeaderArea", CAP_HEADER,  isZh);
            byte[] zVolArea = CompressAndVerifyQml(ApplyStyleFlag(qmlVolArea, showVolBar), "VolumeArea", CAP_VOLAREA, isZh);
            byte[] rawStat  = utf8Strict.GetBytes(qmlStatus.Replace("\r\n", "\n").Trim() + "\n");
            if (rawStat.Length > CAP_STATUS)
                throw new Exception(string.Format("StatusBar ({0}B) > {1}B", rawStat.Length, CAP_STATUS));
            rep.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", "HeaderArea (ZLIB)", OFF_HEADER,  zHeader.Length,  CAP_HEADER,  unit));
            rep.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", "VolumeArea (ZLIB)", OFF_VOLAREA, zVolArea.Length, CAP_VOLAREA, unit));
            rep.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", "StatusBar  (RAW)",  OFF_STATUS,  rawStat.Length,  CAP_STATUS,  unit));
        }
        byte[] zScrub   = CompressAndVerifyQml(ApplyTrackFlag(qmlScrub, centerTrack),   "ScrubBar",   CAP_SCRUB,   isZh);
        byte[] zAbScrub = CompressAndVerifyQml(ApplyTrackFlag(qmlAbScrub, centerTrack), "AbScrubBar", CAP_ABSCRUB, isZh);
        string sTag  = centerTrack ? "ScrubBar   (ZLIB)" : "ScrubBar   (OFF)";
        string abTag = centerTrack ? "AbScrubBar (ZLIB)" : "AbScrubBar (OFF)";
        rep.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", sTag,  OFF_SCRUB,   zScrub.Length,   CAP_SCRUB,   unit));
        rep.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", abTag, OFF_ABSCRUB, zAbScrub.Length, CAP_ABSCRUB, unit));
        return rep.ToString().TrimEnd();
    }
    private static void WriteSlot(byte[] app, int off, int cap, byte[] payload, string label, bool isZh, StringBuilder report) {
        if (payload.Length > cap) {
            string fmt = isZh
                ? "{0} \u6570\u636E\u5927\u5C0F ({1}B) \u8D85\u51FA\u69FD\u4F4D\u4E0A\u9650 ({2}B)"
                : "{0} payload ({1}B) exceeds slot limit ({2}B)";
            throw new Exception(string.Format(fmt, label, payload.Length, cap));
        }
        WriteBE32(app, off, (uint)payload.Length);
        Buffer.BlockCopy(payload, 0, app, off + 4, payload.Length);
        for (int i = off + 4 + payload.Length; i < off + 4 + cap; i++) app[i] = 0;
        string unit = isZh ? "\u5B57\u8282" : "Bytes";
        report.AppendLine(string.Format("  [OK] {0,-20} @0x{1:X6}: {2,4} / {3,4} {4}", label, off, payload.Length, cap, unit));
    }
    public static string PatchBinary(string inPath, string outPath, string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, int topBarMode, bool centerTrack, bool isZh) {
        byte[] app = File.ReadAllBytes(inPath);
        if (!HasValidWalkmanSlots(app)) {
            string msg = isZh
                ? "\u8F93\u5165\u6587\u4EF6\u4E0D\u5339\u914D Walkman One 3.02 \u7684 QML \u8D44\u6E90\u69FD\u4F4D\u7ED3\u6784: "
                : "Input binary does not match Walkman One 3.02 QML resource slot structure: ";
            throw new Exception(msg + inPath);
        }
        UTF8Encoding utf8Strict = new UTF8Encoding(false, true);
        StringBuilder rep = new StringBuilder();
        if (topBarMode > 0) {
            bool showVolBar = (topBarMode == 2);
            byte[] zHeader  = CompressAndVerifyQml(ApplyStyleFlag(qmlHeader, showVolBar),  "HeaderArea", CAP_HEADER,  isZh);
            byte[] zVolArea = CompressAndVerifyQml(ApplyStyleFlag(qmlVolArea, showVolBar), "VolumeArea", CAP_VOLAREA, isZh);
            byte[] rawStat  = utf8Strict.GetBytes(qmlStatus.Replace("\r\n", "\n").Trim() + "\n");
            WriteSlot(app, OFF_HEADER,  CAP_HEADER,  zHeader,  "HeaderArea (ZLIB)", isZh, rep);
            WriteSlot(app, OFF_VOLAREA, CAP_VOLAREA, zVolArea, "VolumeArea (ZLIB)", isZh, rep);
            WriteSlot(app, OFF_STATUS,  CAP_STATUS,  rawStat,  "StatusBar  (RAW)",  isZh, rep);
        }
        if (centerTrack) {
            byte[] zScrub   = CompressAndVerifyQml(ApplyTrackFlag(qmlScrub, true),   "ScrubBar",   CAP_SCRUB,   isZh);
            byte[] zAbScrub = CompressAndVerifyQml(ApplyTrackFlag(qmlAbScrub, true), "AbScrubBar", CAP_ABSCRUB, isZh);
            WriteSlot(app, OFF_SCRUB,   CAP_SCRUB,   zScrub,   "ScrubBar   (ZLIB)", isZh, rep);
            WriteSlot(app, OFF_ABSCRUB, CAP_ABSCRUB, zAbScrub, "AbScrubBar (ZLIB)", isZh, rep);
        } else if (!IsScrubSlotsStock(app)) {
            byte[] zScrub   = CompressAndVerifyQml(ApplyTrackFlag(qmlScrub, false),   "ScrubBar",   CAP_SCRUB,   isZh);
            byte[] zAbScrub = CompressAndVerifyQml(ApplyTrackFlag(qmlAbScrub, false), "AbScrubBar", CAP_ABSCRUB, isZh);
            WriteSlot(app, OFF_SCRUB,   CAP_SCRUB,   zScrub,   "ScrubBar   (OFF)",  isZh, rep);
            WriteSlot(app, OFF_ABSCRUB, CAP_ABSCRUB, zAbScrub, "AbScrubBar (OFF)",  isZh, rep);
        }
        if (rep.Length == 0) {
            rep.AppendLine(isZh ? "  [OK] \u4FDD\u6301\u73B0\u6709 QML \u69FD\u4F4D\u4E0D\u53D8" : "  [OK] Kept existing QML slots unchanged");
        }
        File.WriteAllBytes(outPath, app);
        string shaLabel = isZh ? "  \u4FEE\u8865\u540E SHA-256: {0}" : "  Patched SHA-256: {0}";
        rep.AppendFormat(shaLabel, Sha256Hex(app));
        return rep.ToString();
    }
    private static bool FrameHasPixels(byte[] raw, int offset, int width, int height, int stride, int pel, int bpp) {
        for (int y = 0; y < height; y += 2) {
            int row = offset + y * stride;
            for (int x = 0; x < width; x += 4) {
                int si = row + x * pel;
                if (bpp == 16) {
                    if (raw[si] != 0 || raw[si + 1] != 0) return true;
                } else {
                    if (raw[si] != 0 || raw[si + 1] != 0 || raw[si + 2] != 0) return true;
                }
            }
        }
        return false;
    }
    public static int FindActiveFrameOffset(byte[] raw, int width, int height, int bpp, int stride, int panY) {
        if (raw == null || width <= 0 || height <= 0) return -1;
        int pel = Math.Max(2, bpp / 8);
        if (stride <= 0) stride = width * pel;
        int frameBytes = stride * height;
        if (raw.Length < frameBytes) return -1;
        int panOff = panY * stride;
        if (panOff >= 0 && (panOff + frameBytes) <= raw.Length) {
            if (FrameHasPixels(raw, panOff, width, height, stride, pel, bpp)) return panOff;
        }
        int pages = raw.Length / frameBytes;
        for (int p = 0; p < pages; p++) {
            int off = p * frameBytes;
            if (FrameHasPixels(raw, off, width, height, stride, pel, bpp)) return off;
        }
        return -1;
    }
    public static byte[] DecodeFrameToBgra(byte[] raw, int offset, int width, int height, int bpp, int stride, bool swapRB) {
        int pel = Math.Max(2, bpp / 8);
        if (stride <= 0) stride = width * pel;
        byte[] bgra = new byte[width * height * 4];
        for (int y = 0; y < height; y++) {
            int sRow = offset + y * stride;
            int dRow = y * width * 4;
            for (int x = 0; x < width; x++) {
                int si = sRow + x * pel;
                int di = dRow + x * 4;
                byte r, g, b;
                if (bpp == 16) {
                    int v = raw[si] | (raw[si + 1] << 8);
                    r = (byte)(((v >> 11) & 0x1F) * 255 / 31);
                    g = (byte)(((v >> 5)  & 0x3F) * 255 / 63);
                    b = (byte)((v & 0x1F) * 255 / 31);
                    if (swapRB) { byte t = r; r = b; b = t; }
                } else {
                    byte c0 = raw[si];
                    byte c1 = raw[si + 1];
                    byte c2 = raw[si + 2];
                    if (swapRB) { r = c0; g = c1; b = c2; }
                    else        { b = c0; g = c1; r = c2; }
                }
                bgra[di]     = b;
                bgra[di + 1] = g;
                bgra[di + 2] = r;
                bgra[di + 3] = 255;
            }
        }
        return bgra;
    }
}
