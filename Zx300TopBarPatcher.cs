using System;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;

public static class Zx300TopBarPatcher {
    public const int OFF_HEADER  = 0x5EFF13; public const int CAP_HEADER  = 733;
    public const int OFF_VOLAREA = 0x5FEFD6; public const int CAP_VOLAREA = 2204;
    public const int OFF_STATUS  = 0x5E7B36; public const int CAP_STATUS  = 2444;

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
        return app != null && app.Length > 0x650000 &&
               app[0] == 0x7F && app[1] == 0x45 && app[2] == 0x4C && app[3] == 0x46;
    }

    public static bool IsStockUnpatched(byte[] app) {
        if (!IsElfBinary(app)) return false;
        return ReadBE32(app, OFF_HEADER)  == CAP_HEADER  &&
               ReadBE32(app, OFF_VOLAREA) == CAP_VOLAREA &&
               ReadBE32(app, OFF_STATUS)  == CAP_STATUS;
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

    public static string PatchBinary(string inPath, string outPath, string qmlHeader, string qmlVolArea, string qmlStatus, bool isZh) {
        byte[] app = File.ReadAllBytes(inPath);
        if (!IsStockUnpatched(app)) {
            string msg = isZh
                ? "\u8F93\u5165\u6587\u4EF6\u4E0D\u5339\u914D\u539F\u7248 Walkman One 3.02 \u7684 QML \u69FD\u4F4D\u957F\u5EA6: "
                : "Input binary does not match stock Walkman One 3.02 QML slot lengths: ";
            throw new Exception(msg + inPath);
        }

        UTF8Encoding utf8Strict = new UTF8Encoding(false, true);
        byte[] rawHeader  = utf8Strict.GetBytes(qmlHeader.Replace("\r\n", "\n").Trim() + "\n");
        byte[] rawVolArea = utf8Strict.GetBytes(qmlVolArea.Replace("\r\n", "\n").Trim() + "\n");
        byte[] rawStatus  = utf8Strict.GetBytes(qmlStatus.Replace("\r\n", "\n").Trim() + "\n");

        byte[] zHeader  = QCompress(rawHeader);
        byte[] zVolArea = QCompress(rawVolArea);

        if (utf8Strict.GetString(QUncompressVerify(zHeader)) != utf8Strict.GetString(rawHeader))
            throw new Exception(isZh ? "HeaderArea Zlib \u91CD\u538B\u7F29\u6821\u9A8C\u5931\u8D25" : "HeaderArea zlib round-trip check failed");
        if (utf8Strict.GetString(QUncompressVerify(zVolArea)) != utf8Strict.GetString(rawVolArea))
            throw new Exception(isZh ? "VolumeArea Zlib \u91CD\u538B\u7F29\u6821\u9A8C\u5931\u8D25" : "VolumeArea zlib round-trip check failed");

        StringBuilder rep = new StringBuilder();
        WriteSlot(app, OFF_HEADER,  CAP_HEADER,  zHeader,   "HeaderArea (ZLIB)", isZh, rep);
        WriteSlot(app, OFF_VOLAREA, CAP_VOLAREA, zVolArea,  "VolumeArea (ZLIB)", isZh, rep);
        WriteSlot(app, OFF_STATUS,  CAP_STATUS,  rawStatus, "StatusBar  (RAW)",  isZh, rep);

        File.WriteAllBytes(outPath, app);
        string shaLabel = isZh ? "  \u4FEE\u8865\u540E SHA-256: {0}" : "  Patched SHA-256: {0}";
        rep.AppendFormat(shaLabel, Sha256Hex(app));
        return rep.ToString();
    }
}