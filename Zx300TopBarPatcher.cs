using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
public static class Zx300TopBarPatcher
{
    public const int OFF_HEADER    = 0x5EFF13;
    public const int CAP_HEADER    = 733;
    public const int OFF_VOLAREA   = 0x5FEFD6;
    public const int CAP_VOLAREA   = 2204;
    public const int OFF_STATUS    = 0x5E7B36;
    public const int CAP_STATUS    = 2444;
    public const int OFF_SCRUB     = 0x5EDCCC;
    public const int CAP_SCRUB     = 2416;
    public const int OFF_ABSCRUB   = 0x68706F;
    public const int CAP_ABSCRUB   = 1865;
    public const int OFF_BPC       = 0x5EC469;
    public const int CAP_BPC       = 1939;
    public const int OFF_SYNCLYRIC = 0x635FB6;
    public const int CAP_SYNCLYRIC = 4347;
    public const int OFF_LYRICWRAP = 0x6370B5;
    public const int CAP_LYRICWRAP = 107;
    public const int OFF_LYRICHOST = 0x637124;
    public const int CAP_LYRICHOST = 3015;
    private static readonly UTF8Encoding Utf8Strict = new UTF8Encoding(false, true);
    private static readonly UTF8Encoding Utf8NoBom  = new UTF8Encoding(false);
    public static string Sha256Hex(byte[] data)
    {
        using (var sha = SHA256.Create())
        {
            byte[] hash = sha.ComputeHash(data);
            var sb = new StringBuilder(hash.Length * 2);
            for (int i = 0; i < hash.Length; i++) sb.Append(hash[i].ToString("x2"));
            return sb.ToString();
        }
    }
    public static int ReadBE32(byte[] buf, int off)
    {
        if (buf == null || off < 0 || off + 4 > buf.Length) return -1;
        if (buf[off] > 0x0F) return -1;
        return ((int)buf[off] << 24) | ((int)buf[off + 1] << 16) | ((int)buf[off + 2] << 8) | (int)buf[off + 3];
    }
    private static void WriteBE32(byte[] buf, int off, int val)
    {
        buf[off]     = (byte)((val >> 24) & 0xFF);
        buf[off + 1] = (byte)((val >> 16) & 0xFF);
        buf[off + 2] = (byte)((val >> 8) & 0xFF);
        buf[off + 3] = (byte)(val & 0xFF);
    }
    private static uint ComputeAdler32(byte[] data, int offset, int count)
    {
        uint s1 = 1, s2 = 0;
        int end = offset + count;
        for (int i = offset; i < end; i++)
        {
            s1 = (s1 + data[i]) % 65521;
            s2 = (s2 + s1) % 65521;
        }
        return (s2 << 16) | s1;
    }
    public static byte[] QCompress(byte[] rawUtf8)
    {
        byte[] deflateBytes;
        using (var ms = new MemoryStream())
        {
            using (var ds = new DeflateStream(ms, CompressionLevel.Optimal, true))
            {
                ds.Write(rawUtf8, 0, rawUtf8.Length);
            }
            deflateBytes = ms.ToArray();
        }
        uint adler = ComputeAdler32(rawUtf8, 0, rawUtf8.Length);
        byte[] outBuf = new byte[4 + 2 + deflateBytes.Length + 4];
        WriteBE32(outBuf, 0, rawUtf8.Length);
        outBuf[4] = 0x78;
        outBuf[5] = 0x9C;
        Buffer.BlockCopy(deflateBytes, 0, outBuf, 6, deflateBytes.Length);
        int adlerPos = 6 + deflateBytes.Length;
        outBuf[adlerPos]     = (byte)((adler >> 24) & 0xFF);
        outBuf[adlerPos + 1] = (byte)((adler >> 16) & 0xFF);
        outBuf[adlerPos + 2] = (byte)((adler >> 8) & 0xFF);
        outBuf[adlerPos + 3] = (byte)(adler & 0xFF);
        return outBuf;
    }
    public static string QUncompressVerify(byte[] slotPayload)
    {
        if (slotPayload == null || slotPayload.Length <= 10)
            throw new InvalidDataException("ZLIB payload too short.");
        int uLen = ReadBE32(slotPayload, 0);
        if (uLen <= 0 || uLen > 500000)
            throw new InvalidDataException("Invalid ZLIB uncompressed size.");
        if (slotPayload[4] != 0x78)
            throw new InvalidDataException("Missing ZLIB 0x78 magic.");
        byte[] decomp;
        using (var ms = new MemoryStream(slotPayload, 6, slotPayload.Length - 10))
        using (var ds = new DeflateStream(ms, CompressionMode.Decompress))
        using (var outMs = new MemoryStream())
        {
            ds.CopyTo(outMs);
            decomp = outMs.ToArray();
        }
        if (decomp.Length != uLen)
            throw new InvalidDataException("ZLIB uncompressed byte count mismatch.");
        int aPos = slotPayload.Length - 4;
        uint expectedAdler = ((uint)slotPayload[aPos] << 24)
                           | ((uint)slotPayload[aPos + 1] << 16)
                           | ((uint)slotPayload[aPos + 2] << 8)
                           | (uint)slotPayload[aPos + 3];
        uint actualAdler = ComputeAdler32(decomp, 0, decomp.Length);
        if (expectedAdler != actualAdler)
            throw new InvalidDataException("ZLIB Adler-32 checksum mismatch.");
        return Utf8Strict.GetString(decomp);
    }
    public static bool IsElfBinary(byte[] app)
    {
        return app != null && app.Length > 0x690000
            && app[0] == 0x7F && app[1] == (byte)'E' && app[2] == (byte)'L' && app[3] == (byte)'F';
    }
    public static int ResolveSlotHeaderOffset(byte[] app, int nominalOff, int cap, bool isZlib)
    {
        int[] deltas = new int[] { 0, -4, 4 };
        for (int i = 0; i < deltas.Length; i++)
        {
            int hdr = nominalOff + deltas[i];
            if (hdr < 0 || hdr + 4 + cap > app.Length) continue;
            int pLen = ReadBE32(app, hdr);
            if (pLen <= 12 || pLen > cap) continue;
            if (isZlib)
            {
                int uLen = ReadBE32(app, hdr + 4);
                if (uLen >= 24 && uLen <= 500000 && app[hdr + 8] == 0x78)
                {
                    try
                    {
                        byte[] sub = new byte[pLen];
                        Buffer.BlockCopy(app, hdr + 4, sub, 0, pLen);
                        string txt = QUncompressVerify(sub);
                        if (txt.IndexOf("import QtQuick", StringComparison.Ordinal) >= 0)
                            return hdr;
                    }
                    catch { }
                }
            }
            else
            {
                try
                {
                    string txt = Utf8Strict.GetString(app, hdr + 4, pLen);
                    if (txt.IndexOf("import QtQuick", StringComparison.Ordinal) >= 0)
                    {
                        bool clean = true;
                        for (int c = 0; c < txt.Length; c++)
                        {
                            char ch = txt[c];
                            if (ch < 32 && ch != '\n' && ch != '\r' && ch != '\t') { clean = false; break; }
                        }
                        if (clean) return hdr;
                    }
                }
                catch { }
            }
        }
        return -1;
    }
    private static string ReadSlotText(byte[] app, int nominalOff, int cap, bool isZlib)
    {
        int hdr = ResolveSlotHeaderOffset(app, nominalOff, cap, isZlib);
        if (hdr < 0)
            throw new InvalidOperationException("Cannot locate valid QRC slot at 0x" + nominalOff.ToString("X6"));
        int pLen = ReadBE32(app, hdr);
        if (isZlib)
        {
            byte[] sub = new byte[pLen];
            Buffer.BlockCopy(app, hdr + 4, sub, 0, pLen);
            return QUncompressVerify(sub);
        }
        return Utf8Strict.GetString(app, hdr + 4, pLen);
    }
    public static bool HasValidWalkmanSlots(byte[] app)
    {
        if (!IsElfBinary(app)) return false;
        return ResolveSlotHeaderOffset(app, OFF_HEADER,    CAP_HEADER,    true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_VOLAREA,   CAP_VOLAREA,   true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_STATUS,    CAP_STATUS,    false) >= 0
            && ResolveSlotHeaderOffset(app, OFF_SCRUB,     CAP_SCRUB,     true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_ABSCRUB,   CAP_ABSCRUB,   true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_BPC,       CAP_BPC,       true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_SYNCLYRIC, CAP_SYNCLYRIC, true)  >= 0
            && ResolveSlotHeaderOffset(app, OFF_LYRICWRAP, CAP_LYRICWRAP, false) >= 0
            && ResolveSlotHeaderOffset(app, OFF_LYRICHOST, CAP_LYRICHOST, false) >= 0;
    }
    public static bool IsStockUnpatched(byte[] app)
    {
        if (!HasValidWalkmanSlots(app)) return false;
        int h1 = ResolveSlotHeaderOffset(app, OFF_HEADER,    CAP_HEADER,    true);
        int h2 = ResolveSlotHeaderOffset(app, OFF_VOLAREA,   CAP_VOLAREA,   true);
        int h3 = ResolveSlotHeaderOffset(app, OFF_STATUS,    CAP_STATUS,    false);
        int h4 = ResolveSlotHeaderOffset(app, OFF_SCRUB,     CAP_SCRUB,     true);
        int h5 = ResolveSlotHeaderOffset(app, OFF_ABSCRUB,   CAP_ABSCRUB,   true);
        int hB = ResolveSlotHeaderOffset(app, OFF_BPC,       CAP_BPC,       true);
        int h6 = ResolveSlotHeaderOffset(app, OFF_SYNCLYRIC, CAP_SYNCLYRIC, true);
        int hW = ResolveSlotHeaderOffset(app, OFF_LYRICWRAP, CAP_LYRICWRAP, false);
        int h7 = ResolveSlotHeaderOffset(app, OFF_LYRICHOST, CAP_LYRICHOST, false);
        if (ReadBE32(app, h1) != CAP_HEADER)    return false;
        if (ReadBE32(app, h2) != CAP_VOLAREA)   return false;
        if (ReadBE32(app, h3) != CAP_STATUS)    return false;
        if (ReadBE32(app, h4) != CAP_SCRUB)     return false;
        if (ReadBE32(app, h5) != CAP_ABSCRUB)   return false;
        if (ReadBE32(app, hB) != CAP_BPC)       return false;
        if (ReadBE32(app, h6) != CAP_SYNCLYRIC) return false;
        if (ReadBE32(app, hW) != CAP_LYRICWRAP) return false;
        if (ReadBE32(app, h7) != CAP_LYRICHOST) return false;
        string statusTxt = ReadSlotText(app, OFF_STATUS, CAP_STATUS, false);
        if (statusTxt.IndexOf("showBar", StringComparison.Ordinal) >= 0)
            return false;
        string wrapTxt = ReadSlotText(app, OFF_LYRICWRAP, CAP_LYRICWRAP, false);
        if (!Regex.IsMatch(wrapTxt, @"\bpopup_area_position_y\s*:\s*82\b"))
            return false;
        string hostTxt = ReadSlotText(app, OFF_LYRICHOST, CAP_LYRICHOST, false);
        if (hostTxt.IndexOf("/*LMOD*/", StringComparison.Ordinal) >= 0)
            return false;
        return true;
    }
    public static bool IsCompatiblePatched(byte[] app)
    {
        return HasValidWalkmanSlots(app) && !IsStockUnpatched(app);
    }
    public static string ApplyStyleFlag(string qmlTemplate, bool showVolBar)
    {
        string norm = qmlTemplate.TrimStart('\uFEFF').Replace("\r\n", "\n");
        string val = showVolBar ? "true" : "false";
        return Regex.Replace(norm, @"(\bproperty\s+bool\s+(?:showBar|useVolumeArea)\s*:\s*)(?:true|false)\b", "${1}" + val);
    }
    public static string ApplyTrackFlag(string qmlTemplate, bool centerTrack)
    {
        string norm = qmlTemplate.TrimStart('\uFEFF').Replace("\r\n", "\n");
        string val = centerTrack ? "true" : "false";
        return Regex.Replace(norm, @"(\bproperty\s+bool\s+centerTrack\s*:\s*)(?:true|false)\b", "${1}" + val);
    }
    public static string ApplyLyricBpcFlag(string qmlBpcTemplate, bool hideTitleOnLyric)
    {
        string norm = CompactQmlForZlib(qmlBpcTemplate.TrimStart('\uFEFF').Replace("\r\n", "\n"));
        string val = hideTitleOnLyric ? "true" : "false";
        return Regex.Replace(norm, @"(\bproperty\s+bool\s+hideTitleOnLyric\s*:\s*)(?:true|false)\b", "${1}" + val);
    }
    private static int CountBraceDelta(string line)
    {
        int delta = 0;
        bool inStr = false;
        for (int i = 0; i < line.Length; i++)
        {
            char c = line[i];
            if (!inStr && c == '/' && i + 1 < line.Length && line[i + 1] == '/')
                break;
            if (c == '"' && (i == 0 || line[i - 1] != '\\'))
                inStr = !inStr;
            else if (!inStr)
            {
                if (c == '{') delta++;
                else if (c == '}') delta--;
            }
        }
        return delta;
    }
    private static string RewriteQmlComponentById(
        string qml,
        string targetId,
        string newComponentType,
        string[] dropSubBlocks,
        string[] dropPropPrefixes,
        string[] insertLinesAfterId)
    {
        string[] lines = qml.Replace("\r\n", "\n").Split('\n');
        var idPattern = new Regex(@"^\s*id\s*:\s*" + Regex.Escape(targetId) + @"\b");
        int idLine = -1;
        for (int i = 0; i < lines.Length; i++)
        {
            if (idPattern.IsMatch(lines[i])) { idLine = i; break; }
        }
        if (idLine < 0) return qml;
        int openLine = -1;
        for (int i = idLine; i >= 0; i--)
        {
            if (lines[i].IndexOf('{') >= 0) { openLine = i; break; }
        }
        if (openLine < 0) return qml;
        int depth = 0;
        int closeLine = -1;
        for (int i = openLine; i < lines.Length; i++)
        {
            depth += CountBraceDelta(lines[i]);
            if (depth == 0) { closeLine = i; break; }
        }
        if (closeLine < 0) return qml;
        if (!string.IsNullOrEmpty(newComponentType))
        {
            if (Regex.IsMatch(lines[openLine].Trim(), @"^\{") && openLine > 0)
            {
                int typeLine = openLine - 1;
                lines[typeLine] = Regex.Replace(lines[typeLine], @"^(\s*)[A-Za-z0-9_.]+", "${1}" + newComponentType);
            }
            else
            {
                lines[openLine] = Regex.Replace(lines[openLine], @"^(\s*)[A-Za-z0-9_.]+\s*\{", "${1}" + newComponentType + " {");
            }
        }
        string indent = Regex.Match(lines[idLine], @"^\s*").Value;
        var outLines = new List<string>(lines.Length + 12);
        for (int i = 0; i <= openLine; i++) outLines.Add(lines[i]);
        int relDepth = CountBraceDelta(lines[openLine]);
        int skipUntilDepth = -1;
        bool waitingNextLineOpenBrace = false;
        for (int i = openLine + 1; i < closeLine; i++)
        {
            string line = lines[i];
            string trimmed = line.Trim();
            int d = CountBraceDelta(line);
            if (waitingNextLineOpenBrace)
            {
                relDepth += d;
                waitingNextLineOpenBrace = false;
                if (relDepth > 1) skipUntilDepth = 1;
                continue;
            }
            if (skipUntilDepth >= 0)
            {
                relDepth += d;
                if (relDepth <= skipUntilDepth) skipUntilDepth = -1;
                continue;
            }
            if (i == idLine)
            {
                outLines.Add(line);
                if (insertLinesAfterId != null)
                {
                    for (int k = 0; k < insertLinesAfterId.Length; k++)
                    {
                        outLines.Add(indent + insertLinesAfterId[k]);
                    }
                }
                relDepth += d;
                continue;
            }
            if (relDepth == 1)
            {
                bool dropBlock = false;
                if (dropSubBlocks != null)
                {
                    for (int b = 0; b < dropSubBlocks.Length; b++)
                    {
                        string blk = Regex.Escape(dropSubBlocks[b]);
                        if (Regex.IsMatch(trimmed, @"^" + blk + @"\s*\{"))
                        {
                            dropBlock = true;
                            break;
                        }
                        if (d == 0 && Regex.IsMatch(trimmed, @"^" + blk + @"$") && (i + 1 < closeLine) && lines[i + 1].Trim().StartsWith("{"))
                        {
                            dropBlock = true;
                            waitingNextLineOpenBrace = true;
                            break;
                        }
                    }
                }
                if (dropBlock)
                {
                    if (!waitingNextLineOpenBrace)
                    {
                        skipUntilDepth = 1;
                        relDepth += d;
                        if (relDepth <= skipUntilDepth) skipUntilDepth = -1;
                    }
                    continue;
                }
                bool dropProp = false;
                if (dropPropPrefixes != null && d == 0)
                {
                    for (int p = 0; p < dropPropPrefixes.Length; p++)
                    {
                        if (Regex.IsMatch(trimmed, @"^" + dropPropPrefixes[p] + @"\s*:"))
                        {
                            dropProp = true;
                            break;
                        }
                    }
                }
                if (dropProp)
                {
                    relDepth += d;
                    continue;
                }
            }
            outLines.Add(line);
            relDepth += d;
        }
        for (int i = closeLine; i < lines.Length; i++) outLines.Add(lines[i]);
        return string.Join("\n", outLines.ToArray());
    }
    public static string CompactQmlForZlib(string qml)
    {
        string[] lines = qml.Replace("\r\n", "\n").Split('\n');
        var sb = new StringBuilder(qml.Length);
        for (int i = 0; i < lines.Length; i++)
        {
            string trimmed = lines[i].Trim();
            if (trimmed.Length == 0) continue;
            if (trimmed.StartsWith("//") && trimmed.IndexOf("@LYRIC_MASK_COLOR", StringComparison.Ordinal) < 0)
                continue;
            if (sb.Length > 0) sb.Append('\n');
            sb.Append(trimmed);
        }
        return sb.ToString();
    }
    public static string TransformStockSyncLyricQml(string stockQml, string maskColorLine)
    {
        string text = stockQml.TrimStart('\uFEFF').Replace("\r\n", "\n");
        text = Regex.Replace(text, @"(\bpopup_area_position_y\s*:\s*)\d+", "${1}74");
        text = Regex.Replace(text, @"(\bpopup_area_height\s*:\s*)\d+", "${1}400");
        text = Regex.Replace(text, @"(\bpopup_area_width\s*:\s*)\d+", "${1}400");
        text = Regex.Replace(text, @"(\bno_lyric_text_width\s*:\s*)\d+", "${1}360");
        text = Regex.Replace(text, @"(\btext_left_margin\s*:\s*)\d+", "${1}20");
        text = Regex.Replace(text, @"(\btext_right_margin\s*:\s*)\d+", "${1}20");
        text = RewriteQmlComponentById(
            text,
            "backGround",
            null,
            new string[] { "anchors" },
            new string[] { @"anchors\.[A-Za-z]+", "x", "y", "width", "height", "clip" },
            new string[] {
                "anchors.horizontalCenter: parent.horizontalCenter",
                "y: (screenController.y > 0) ? (screenController.y + 8) : syncLyricDisp.popup_area_position_y",
                "width: 400",
                "height: syncLyricDisp.popup_area_height",
                "clip: true"
            }
        );
        text = RewriteQmlComponentById(
            text,
            "popupArea",
            "Rectangle",
            new string[] { "anchors", "border", "sourceSize" },
            new string[] { @"anchors\.[A-Za-z]+", "x", "y", "width", "height", "source", "color", "fillMode", "asynchronous", "cache", "smooth", "mipmap", "mirror" },
            new string[] {
                "anchors.fill: parent",
                maskColorLine
            }
        );
        text = RewriteQmlComponentById(
            text,
            "view",
            null,
            null,
            new string[] { "clip" },
            new string[] { "clip: true" }
        );
        text = RewriteQmlComponentById(
            text,
            "upperMaskImage",
            null,
            null,
            new string[] { "visible", "opacity" },
            new string[] { "visible: false", "opacity: 0" }
        );
        text = RewriteQmlComponentById(
            text,
            "lowerMaskImage",
            null,
            null,
            new string[] { "visible", "opacity" },
            new string[] { "visible: false", "opacity: 0" }
        );
        text = RewriteQmlComponentById(
            text,
            "lyricsOff",
            null,
            null,
            new string[] { "opacity" },
            new string[] { "opacity: 0.78" }
        );
        return CompactQmlForZlib(text);
    }
    public static string BuildOverlaySyncLyricTemplate(byte[] stockApp)
    {
        string stockLyric = ReadSlotText(stockApp, OFF_SYNCLYRIC, CAP_SYNCLYRIC, true);
        return TransformStockSyncLyricQml(stockLyric, "color: \"#80000000\" // @LYRIC_MASK_COLOR");
    }
    public static string BuildFinalLyricQml(string qmlTemplate, byte[] sourceAppOrNull, int lyricMode, bool isZh)
    {
        string maskHex;
        if (lyricMode == 1) maskHex = "#80000000";
        else if (lyricMode == 2) maskHex = "#B3000000";
        else throw new ArgumentOutOfRangeException("lyricMode");
        string norm = (qmlTemplate ?? "").TrimStart('\uFEFF').Replace("\r\n", "\n");
        bool isAutoStub = string.IsNullOrWhiteSpace(norm)
                       || norm.IndexOf("@AUTO_TRANSFORM_FROM_BINARY", StringComparison.Ordinal) >= 0;
        if (isAutoStub)
        {
            if (sourceAppOrNull == null)
            {
                throw new InvalidOperationException(isZh
                    ? "SyncLyricDisp.qml 为动态提取模板，需要传入主程序二进制进行原地转换。"
                    : "SyncLyricDisp.qml uses dynamic binary extraction and requires a binary image.");
            }
            string stockQml = ReadSlotText(sourceAppOrNull, OFF_SYNCLYRIC, CAP_SYNCLYRIC, true);
            return TransformStockSyncLyricQml(stockQml, "color: \"" + maskHex + "\"");
        }
        if (norm.IndexOf("__LYRIC_MASK_COLOR__", StringComparison.Ordinal) >= 0)
            return norm.Replace("__LYRIC_MASK_COLOR__", maskHex);
        var tagged = new Regex(@"color\s*:\s*""#[0-9A-Fa-f]{6,8}""\s*//\s*@LYRIC_MASK_COLOR");
        if (tagged.IsMatch(norm))
            return tagged.Replace(norm, "color: \"" + maskHex + "\"", 1);
        var popupFallback = new Regex(@"(id\s*:\s*popupArea\b[\s\S]{0,200}?color\s*:\s*"")#[0-9A-Fa-f]{6,8}("")");
        if (popupFallback.IsMatch(norm))
            return popupFallback.Replace(norm, "${1}" + maskHex + "${2}", 1);
        throw new InvalidOperationException(isZh
            ? "在 SyncLyricDisp.qml 中未找到 @LYRIC_MASK_COLOR 标记。"
            : "Missing @LYRIC_MASK_COLOR marker in SyncLyricDisp.qml.");
    }
    private static int DetectCoverYFromStatusSlot(byte[] app)
    {
        string statusTxt = ReadSlotText(app, OFF_STATUS, CAP_STATUS, false);
        if (Regex.IsMatch(statusTxt, @"\bshowBar\s*:\s*true\b")) return 46;
        if (Regex.IsMatch(statusTxt, @"\bshowBar\s*:\s*false\b")) return 36;
        return 74;
    }
    private static string PatchLyricWrapperRawQml(string wrapQml, bool enableOverlay, int coverY)
    {
        string text = wrapQml.Replace("\r\n", "\n").TrimEnd(' ', '\0');
        string targetY = enableOverlay ? coverY.ToString() : "82";
        return Regex.Replace(text, @"(\bpopup_area_position_y\s*:\s*)\d+", "${1}" + targetY);
    }
    private static string PatchLyricHostRawQml(string hostQml, bool enableOverlay)
    {
        string text = hostQml.Replace("\r\n", "\n").TrimEnd(' ', '\0');
        if (enableOverlay)
        {
            text = Regex.Replace(text, @"(\bpopup_area_position_y\s*:\s*)\d+", "${1}8");
            text = Regex.Replace(text, @"(\bpopup_area_height\s*:\s*)\d+", "${1}400");
            if (text.IndexOf("/*LMOD*/", StringComparison.Ordinal) < 0)
            {
                var ma = new Regex(@"(\bMouseArea\s*\{)");
                text = ma.Replace(text, "${1} enabled:false/*LMOD*/;", 1);
            }
            if (Utf8NoBom.GetByteCount(text) > CAP_LYRICHOST)
                text = Regex.Replace(text, @"^[ \t]*//[^\n]*\n", "", RegexOptions.Multiline);
            if (Utf8NoBom.GetByteCount(text) > CAP_LYRICHOST)
                text = Regex.Replace(text, @"\n[ \t]{4}", "\n  ");
        }
        else
        {
            text = text.Replace(" enabled:false/*LMOD*/;", "");
            text = Regex.Replace(text, @"(\bpopup_area_position_y\s*:\s*)(?:8|36|74)\b", "${1}23");
            text = Regex.Replace(text, @"(\bpopup_area_height\s*:\s*)400\b", "${1}568");
        }
        return text;
    }
    private static void WriteZlibSlot(byte[] app, int nominalOff, int cap, byte[] zPayload, string label, StringBuilder rep)
    {
        if (zPayload.Length > cap)
        {
            throw new InvalidOperationException(string.Format(
                "{0} compressed size ({1} B) exceeds slot capacity ({2} B).", label, zPayload.Length, cap));
        }
        QUncompressVerify(zPayload);
        int hdr = ResolveSlotHeaderOffset(app, nominalOff, cap, true);
        if (hdr < 0) throw new InvalidOperationException("Cannot locate ZLIB header for " + label);
        WriteBE32(app, hdr, zPayload.Length);
        Array.Clear(app, hdr + 4, cap);
        Buffer.BlockCopy(zPayload, 0, app, hdr + 4, zPayload.Length);
        if (rep != null)
            rep.AppendLine(string.Format("  [ZLIB] {0,-36} hdr=0x{1:X6}  {2,4} / {3,4} B", label, hdr, zPayload.Length, cap));
    }
    private static void WriteRawSlot(byte[] app, int nominalOff, int cap, string rawQml, string label, StringBuilder rep)
    {
        string norm = rawQml.TrimStart('\uFEFF').Replace("\r\n", "\n");
        byte[] rawBytes = Utf8NoBom.GetBytes(norm);
        if (rawBytes.Length > cap)
        {
            throw new InvalidOperationException(string.Format(
                "{0} raw UTF-8 size ({1} B) exceeds slot capacity ({2} B).", label, rawBytes.Length, cap));
        }
        int hdr = ResolveSlotHeaderOffset(app, nominalOff, cap, false);
        if (hdr < 0) throw new InvalidOperationException("Cannot locate RAW header for " + label);
        WriteBE32(app, hdr, cap);
        for (int i = 0; i < cap; i++) app[hdr + 4 + i] = 0x20;
        Buffer.BlockCopy(rawBytes, 0, app, hdr + 4, rawBytes.Length);
        if (rep != null)
            rep.AppendLine(string.Format("  [RAW ] {0,-36} hdr=0x{1:X6}  {2,4} / {3,4} B", label, hdr, rawBytes.Length, cap));
    }
    public static string VerifySlotsOnly(string qmlHeader, string qmlVolArea, string qmlStatus, bool showVolBar, bool isZh)
    {
        return VerifySlotsOnly(qmlHeader, qmlVolArea, qmlStatus, "", "", "", "", showVolBar ? 2 : 1, false, 0, isZh);
    }
    public static string VerifySlotsOnly(string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, bool showVolBar, bool centerTrack, bool isZh)
    {
        return VerifySlotsOnly(qmlHeader, qmlVolArea, qmlStatus, qmlScrub, qmlAbScrub, "", "", showVolBar ? 2 : 1, centerTrack, 0, isZh);
    }
    public static string VerifySlotsOnly(string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, int topBarMode, bool centerTrack, bool isZh)
    {
        return VerifySlotsOnly(qmlHeader, qmlVolArea, qmlStatus, qmlScrub, qmlAbScrub, "", "", topBarMode, centerTrack, 0, isZh);
    }
    public static string VerifySlotsOnly(
        string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, string qmlLyric,
        int topBarMode, bool centerTrack, int lyricMode, bool isZh)
    {
        return VerifySlotsOnly(qmlHeader, qmlVolArea, qmlStatus, qmlScrub, qmlAbScrub, qmlLyric, "", topBarMode, centerTrack, lyricMode, isZh);
    }
    public static string VerifySlotsOnly(
        string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, string qmlLyric, string qmlBpc,
        int topBarMode, bool centerTrack, int lyricMode, bool isZh)
    {
        var sb = new StringBuilder();
        if (topBarMode == 1 || topBarMode == 2)
        {
            bool showBar = (topBarMode == 2);
            byte[] zH = QCompress(Utf8NoBom.GetBytes(ApplyStyleFlag(qmlHeader, showBar)));
            byte[] zV = QCompress(Utf8NoBom.GetBytes(ApplyStyleFlag(qmlVolArea, showBar)));
            byte[] rS = Utf8NoBom.GetBytes(ApplyStyleFlag(qmlStatus, showBar));
            if (zH.Length > CAP_HEADER)  throw new InvalidOperationException("HeaderArea overflow: " + zH.Length);
            if (zV.Length > CAP_VOLAREA) throw new InvalidOperationException("VolumeArea overflow: " + zV.Length);
            if (rS.Length > CAP_STATUS)  throw new InvalidOperationException("StatusBar overflow: " + rS.Length);
            QUncompressVerify(zH);
            QUncompressVerify(zV);
            sb.AppendLine(string.Format("  TopBar(mode={0}): Header={1}/{2}, Vol={3}/{4}, Status={5}/{6}",
                topBarMode, zH.Length, CAP_HEADER, zV.Length, CAP_VOLAREA, rS.Length, CAP_STATUS));
        }
        if (!string.IsNullOrWhiteSpace(qmlScrub) && !string.IsNullOrWhiteSpace(qmlAbScrub))
        {
            byte[] zScrub   = QCompress(Utf8NoBom.GetBytes(ApplyTrackFlag(qmlScrub, centerTrack)));
            byte[] zAbScrub = QCompress(Utf8NoBom.GetBytes(ApplyTrackFlag(qmlAbScrub, centerTrack)));
            if (zScrub.Length > CAP_SCRUB)     throw new InvalidOperationException("ScrubBar overflow: " + zScrub.Length);
            if (zAbScrub.Length > CAP_ABSCRUB) throw new InvalidOperationException("AbScrubBar overflow: " + zAbScrub.Length);
            QUncompressVerify(zScrub);
            QUncompressVerify(zAbScrub);
            sb.AppendLine(string.Format("  TrackCenter({0}): Scrub={1}/{2}, AbScrub={3}/{4}",
                centerTrack, zScrub.Length, CAP_SCRUB, zAbScrub.Length, CAP_ABSCRUB));
        }
        if ((lyricMode == 1 || lyricMode == 2) && !string.IsNullOrWhiteSpace(qmlLyric)
            && qmlLyric.IndexOf("@AUTO_TRANSFORM_FROM_BINARY", StringComparison.Ordinal) < 0)
        {
            string finalLyric = BuildFinalLyricQml(qmlLyric, null, lyricMode, isZh);
            byte[] zL = QCompress(Utf8NoBom.GetBytes(finalLyric));
            if (zL.Length > CAP_SYNCLYRIC) throw new InvalidOperationException("SyncLyricDisp overflow: " + zL.Length);
            QUncompressVerify(zL);
            sb.AppendLine(string.Format("  LyricOverlay(mode={0}): SyncLyricDisp={1}/{2}", lyricMode, zL.Length, CAP_SYNCLYRIC));
        }
        if (!string.IsNullOrWhiteSpace(qmlBpc))
        {
            byte[] zBpcOn  = QCompress(Utf8NoBom.GetBytes(ApplyLyricBpcFlag(qmlBpc, true)));
            byte[] zBpcOff = QCompress(Utf8NoBom.GetBytes(ApplyLyricBpcFlag(qmlBpc, false)));
            if (zBpcOn.Length > CAP_BPC)  throw new InvalidOperationException("BasicPlayerControls(on) overflow: " + zBpcOn.Length);
            if (zBpcOff.Length > CAP_BPC) throw new InvalidOperationException("BasicPlayerControls(off) overflow: " + zBpcOff.Length);
            QUncompressVerify(zBpcOn);
            QUncompressVerify(zBpcOff);
            sb.AppendLine(string.Format("  BasicPlayerControls: {0}/{1}", zBpcOn.Length, CAP_BPC));
        }
        return sb.ToString();
    }
    public static string PatchBinary(string inPath, string outPath, string qmlHeader, string qmlVolArea, string qmlStatus, bool showVolBar, bool isZh)
    {
        return PatchBinary(inPath, outPath, qmlHeader, qmlVolArea, qmlStatus, "", "", "", "", showVolBar ? 2 : 1, false, 0, isZh);
    }
    public static string PatchBinary(string inPath, string outPath, string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, int topBarMode, bool centerTrack, bool isZh)
    {
        return PatchBinary(inPath, outPath, qmlHeader, qmlVolArea, qmlStatus, qmlScrub, qmlAbScrub, "", "", topBarMode, centerTrack, 0, isZh);
    }
    public static string PatchBinary(
        string inPath, string outPath,
        string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, string qmlLyric,
        int topBarMode, bool centerTrack, int lyricMode, bool isZh)
    {
        return PatchBinary(inPath, outPath, qmlHeader, qmlVolArea, qmlStatus, qmlScrub, qmlAbScrub, qmlLyric, "", topBarMode, centerTrack, lyricMode, isZh);
    }
    public static string PatchBinary(
        string inPath, string outPath,
        string qmlHeader, string qmlVolArea, string qmlStatus, string qmlScrub, string qmlAbScrub, string qmlLyric, string qmlBpc,
        int topBarMode, bool centerTrack, int lyricMode, bool isZh)
    {
        byte[] app = File.ReadAllBytes(inPath);
        if (!HasValidWalkmanSlots(app))
        {
            throw new InvalidOperationException(isZh
                ? "目标二进制不是兼容的 NW-ZX300 / ZX300A Walkman One 3.02 主程序。"
                : "Target binary is not a compatible NW-ZX300 / ZX300A Walkman One 3.02 executable.");
        }
        var rep = new StringBuilder();
        string inSha = Sha256Hex(app);
        bool isPatchedInput = IsCompatiblePatched(app);
        if (topBarMode == 1 || topBarMode == 2)
        {
            bool showBar = (topBarMode == 2);
            byte[] zHeader = QCompress(Utf8NoBom.GetBytes(ApplyStyleFlag(qmlHeader, showBar)));
            byte[] zVol    = QCompress(Utf8NoBom.GetBytes(ApplyStyleFlag(qmlVolArea, showBar)));
            string rStatus = ApplyStyleFlag(qmlStatus, showBar);
            WriteZlibSlot(app, OFF_HEADER,  CAP_HEADER,  zHeader, "HeaderArea",  rep);
            WriteZlibSlot(app, OFF_VOLAREA, CAP_VOLAREA, zVol,    "VolumeArea",  rep);
            WriteRawSlot (app, OFF_STATUS,  CAP_STATUS,  rStatus, "StatusBar",   rep);
        }
        if ((centerTrack || isPatchedInput) && !string.IsNullOrWhiteSpace(qmlScrub) && !string.IsNullOrWhiteSpace(qmlAbScrub))
        {
            byte[] zScrub   = QCompress(Utf8NoBom.GetBytes(ApplyTrackFlag(qmlScrub, centerTrack)));
            byte[] zAbScrub = QCompress(Utf8NoBom.GetBytes(ApplyTrackFlag(qmlAbScrub, centerTrack)));
            WriteZlibSlot(app, OFF_SCRUB,   CAP_SCRUB,   zScrub,   "ScrubBar",   rep);
            WriteZlibSlot(app, OFF_ABSCRUB, CAP_ABSCRUB, zAbScrub, "AbScrubBar", rep);
        }
        if (lyricMode == 1 || lyricMode == 2)
        {
            string finalLyric = BuildFinalLyricQml(qmlLyric, app, lyricMode, isZh);
            byte[] zLyric = QCompress(Utf8NoBom.GetBytes(finalLyric));
            string tag = (lyricMode == 1) ? "SyncLyricDisp [50% #80000000]" : "SyncLyricDisp [70% #B3000000]";
            WriteZlibSlot(app, OFF_SYNCLYRIC, CAP_SYNCLYRIC, zLyric, tag, rep);
            string wrapOrig = ReadSlotText(app, OFF_LYRICWRAP, CAP_LYRICWRAP, false);
            int coverY = DetectCoverYFromStatusSlot(app);
            string wrapPatched = PatchLyricWrapperRawQml(wrapOrig, true, coverY);
            WriteRawSlot(app, OFF_LYRICWRAP, CAP_LYRICWRAP, wrapPatched, "LyricWrap [y=" + coverY + "]", rep);
            string hostOrig = ReadSlotText(app, OFF_LYRICHOST, CAP_LYRICHOST, false);
            string hostPatched = PatchLyricHostRawQml(hostOrig, true);
            WriteRawSlot(app, OFF_LYRICHOST, CAP_LYRICHOST, hostPatched, "LyricHost [TouchPassthrough]", rep);
            if (!string.IsNullOrWhiteSpace(qmlBpc))
            {
                byte[] zBpc = QCompress(Utf8NoBom.GetBytes(ApplyLyricBpcFlag(qmlBpc, true)));
                WriteZlibSlot(app, OFF_BPC, CAP_BPC, zBpc, "BasicPlayerControls [HideBar]", rep);
            }
        }
        else
        {
            string wrapOrig = ReadSlotText(app, OFF_LYRICWRAP, CAP_LYRICWRAP, false);
            if (!Regex.IsMatch(wrapOrig, @"\bpopup_area_position_y\s*:\s*82\b"))
            {
                string wrapRestored = PatchLyricWrapperRawQml(wrapOrig, false, 82);
                WriteRawSlot(app, OFF_LYRICWRAP, CAP_LYRICWRAP, wrapRestored, "LyricWrap [Restore y=82]", rep);
            }
            string hostOrig = ReadSlotText(app, OFF_LYRICHOST, CAP_LYRICHOST, false);
            if (hostOrig.IndexOf("/*LMOD*/", StringComparison.Ordinal) >= 0)
            {
                string hostRestored = PatchLyricHostRawQml(hostOrig, false);
                WriteRawSlot(app, OFF_LYRICHOST, CAP_LYRICHOST, hostRestored, "LyricHost [RestoreModal]", rep);
            }
            if (isPatchedInput && !string.IsNullOrWhiteSpace(qmlBpc))
            {
                string curBpc = ReadSlotText(app, OFF_BPC, CAP_BPC, true);
                if (curBpc.IndexOf("hideTitleOnLyric", StringComparison.Ordinal) >= 0)
                {
                    byte[] zBpcOff = QCompress(Utf8NoBom.GetBytes(ApplyLyricBpcFlag(qmlBpc, false)));
                    WriteZlibSlot(app, OFF_BPC, CAP_BPC, zBpcOff, "BasicPlayerControls [StockBar]", rep);
                }
            }
        }
        string outSha = Sha256Hex(app);
        string outDir = Path.GetDirectoryName(outPath);
        if (!string.IsNullOrEmpty(outDir) && !Directory.Exists(outDir))
            Directory.CreateDirectory(outDir);
        File.WriteAllBytes(outPath, app);
        rep.AppendLine(string.Format("  SHA-256: {0} -> {1}", inSha.Substring(0, 12), outSha.Substring(0, 12)));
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
