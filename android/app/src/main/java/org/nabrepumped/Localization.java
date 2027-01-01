package org.nabrepumped;

import android.content.Context;
import java.io.*;
import java.nio.ByteBuffer;
import java.nio.charset.*;
import java.util.*;
import java.util.regex.*;

/**
 * Port of tools/merge_int.py. 469e reads localized text from SystemLocalized/<lang>/*.<lang>, while NAB keeps its .int files in System/.
 * Base: 469e's own .int files (files/engine/SystemLocalized/int, from OldUnreal's download: EngineSetup). For each .int in the player's NAB System folder: a package 469e does not ship is copied as it
 * is; a file 469e already has keeps 469e's text and only gains the sections and keys it is missing. Output: files/game/SystemLocalized/int.
 * The commandlet registrations the engine needs to start at all (Engine.ServerCommandlet) are in these files.
 */
public final class Localization {
    static final Pattern SECTION = Pattern.compile("^\\[(.+)\\]\\s*$");

    static final class Text { String s; String enc; }

    static Text read(byte[] b) {
        // same order as the Python tool: utf-8-sig, utf-16, latin-1 (strict decodes)
        Text t = new Text();
        try { int off = (b.length >= 3 && (b[0] & 255) == 0xEF && (b[1] & 255) == 0xBB && (b[2] & 255) == 0xBF) ? 3 : 0;
              t.s = strict("UTF-8").decode(ByteBuffer.wrap(b, off, b.length - off)).toString(); t.enc = "utf-8-sig"; return t; } catch (CharacterCodingException e) { }
        try { int off = 0; String cs = "UTF-16LE";
              if (b.length >= 2 && (b[0] & 255) == 0xFF && (b[1] & 255) == 0xFE) off = 2; else if (b.length >= 2 && (b[0] & 255) == 0xFE && (b[1] & 255) == 0xFF) { off = 2; cs = "UTF-16BE"; }
              t.s = strict(cs).decode(ByteBuffer.wrap(b, off, b.length - off)).toString(); t.enc = "utf-16"; return t; } catch (CharacterCodingException e) { }
        t.s = new String(b, StandardCharsets.ISO_8859_1); t.enc = "latin-1"; return t;
    }
    static CharsetDecoder strict(String n) { return Charset.forName(n).newDecoder().onMalformedInput(CodingErrorAction.REPORT).onUnmappableCharacter(CodingErrorAction.REPORT); }

    static LinkedHashMap<String, List<String>> parse(String t) {
        LinkedHashMap<String, List<String>> secs = new LinkedHashMap<>(); String cur = null;
        for (String l : t.replace("\r\n", "\n").split("\n", -1)) {
            Matcher m = SECTION.matcher(l);
            if (m.matches()) { cur = m.group(1); secs.computeIfAbsent(cur, k -> new ArrayList<>()); continue; }
            if (cur != null && !l.trim().isEmpty()) secs.get(cur).add(l);
        }
        return secs;
    }

    static byte[] encode(String body, String enc) {
        switch (enc) {
            case "utf-16": { byte[] c = body.getBytes(StandardCharsets.UTF_16LE); byte[] o = new byte[c.length + 2]; o[0] = (byte) 0xFF; o[1] = (byte) 0xFE; System.arraycopy(c, 0, o, 2, c.length); return o; }
            case "latin-1": return body.getBytes(StandardCharsets.ISO_8859_1);
            default: return body.getBytes(StandardCharsets.UTF_8);                    // the Python tool writes "utf-8" (no BOM) for utf-8-sig
        }
    }

    static byte[] readAll(InputStream in) throws IOException { try (InputStream i = in; ByteArrayOutputStream o = new ByteArrayOutputStream()) { byte[] buf = new byte[65536]; int k; while ((k = i.read(buf)) > 0) o.write(buf, 0, k); return o.toByteArray(); } }
    static void write(File f, byte[] b) throws IOException { try (OutputStream o = new FileOutputStream(f)) { o.write(b); } }

    /** @return "n copied, m merged" */
    public static String build(Context c, File userSys, File outRoot) throws IOException {
        File dst = new File(outRoot, "int"); dst.mkdirs();
        File[] old = dst.listFiles(); if (old != null) for (File f : old) f.delete();
        File[] base = EngineSetup.textFolder(c).listFiles();
        if (base != null) for (File b : base) if (b.isFile()) write(new File(dst, b.getName()), readAll(new FileInputStream(b)));
        int copied = 0, merged = 0;
        String[] us = userSys.list(); if (us == null) return "no user System folder";
        Arrays.sort(us);
        for (String f : us) {
            if (!f.toLowerCase().endsWith(".int")) continue;
            File sp = new File(userSys, f), dp = new File(dst, f);
            byte[] nb = readAll(new FileInputStream(sp));
            if (!dp.exists()) { write(dp, nb); copied++; continue; }
            Text nt = read(nb), et = read(readAll(new FileInputStream(dp)));
            Map<String, List<String>> nab = parse(nt.s), have = parse(et.s); List<String> add = new ArrayList<>();
            for (Map.Entry<String, List<String>> e : nab.entrySet()) {
                Set<String> keys = new HashSet<>();
                for (String l : have.getOrDefault(e.getKey(), Collections.emptyList())) if (l.contains("=")) keys.add(l.split("=", 2)[0].trim().toLowerCase());
                List<String> nw = new ArrayList<>();
                for (String l : e.getValue()) if (l.contains("=") && !keys.contains(l.split("=", 2)[0].trim().toLowerCase())) nw.add(l);
                if (!nw.isEmpty()) { add.add("[" + e.getKey() + "]"); add.addAll(nw); }
            }
            if (!add.isEmpty()) {
                String body = et.s.replaceAll("[\r\n]+$", "") + "\r\n" + String.join("\r\n", add) + "\r\n";
                write(dp, encode(body, et.enc)); merged++;
            }
        }
        return copied + " copied, " + merged + " merged into 469e's";
    }
}
