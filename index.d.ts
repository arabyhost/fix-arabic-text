/**
 * Arabic text that shows as symbols: what happened to it, and the text it was.
 *
 * The letters are still there in nearly every case. Their bytes were read with the wrong table, so
 * "السلام" became "Ø§Ù„Ø³Ù„Ø§Ù…", "ط§ظ„ط³ظ„ط§ظ…" or "ÇáÓáÇã". Writing the symbols back to bytes with that same table and
 * reading them with the right one gives the letters again, as many times as it happened.
 * Runs in the reader's browser; nothing here sends anything.
 */
/** The upper half (bytes 80 to FF) of each table that text is read with by mistake. \0 is an unused byte. */
declare const TABLES: {
    readonly win1252: "€‚ƒ„…†‡ˆ‰Š‹ŒŽ‘’“”•–—˜™š›œžŸ ¡¢£¤¥¦§¨©ª«¬­®¯°±²³´µ¶·¸¹º»¼½¾¿ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖ×ØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõö÷øùúûüýþÿ";
    readonly win1256: "€پ‚ƒ„…†‡ˆ‰ٹ‹Œچژڈگ‘’“”•–—ک™ڑ›œ‌‍ں ،¢£¤¥¦§¨©ھ«¬­®¯°±²³´µ¶·¸¹؛»¼½¾؟ہءآأؤإئابةتثجحخدذرزسشصض×طظعغـفقكàلâمنهوçèéêëىيîïًٌٍَôُِ÷ّùْûü‎‏ے";
    readonly mac: "ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø¿¡¬√ƒ≈∆«»… ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄€‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ";
    readonly dos437: "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ ";
    readonly dos850: "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜø£Ø×ƒáíóúñÑªº¿®¬½¼¡«»░▒▓│┤ÁÂÀ©╣║╗╝¢¥┐└┴┬├─┼ãÃ╚╔╩╦╠═╬¤ðÐÊËÈıÍÎÏ┘┌█▄¦Ì▀ÓßÔÒõÕµþÞÚÛÙýÝ¯´­±‗¾¶§÷¸°¨·¹³²■ ";
    readonly dos720: "éâàçêëèïîّْô¤ـûùءآأؤ£إئابةتثجحخدذرزسشص«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀ضطظعغفµقكلمنهوىي≡ًٌٍَُِ≈°∙·√ⁿ²■ ";
    readonly iso6: "\u0085 \0\0\0¤\0\0\0\0\0\0\0،­\0\0\0\0\0\0\0\0\0\0\0\0\0؛\0\0\0؟\0ءآأؤإئابةتثجحخدذرزسشصضطظعغ\0\0\0\0\0ـفقكلمنهوىيًٌٍَُِّْ\0\0\0\0\0\0\0\0\0\0\0\0\0";
};
export type Table = keyof typeof TABLES;
/** What happened to a piece of text, in the order it has to be undone. */
export type Step = {
    kind: "utf8";
    as: Table;
} | {
    kind: "win1256" | "iso6";
    as: "win1252" | "mac";
} | {
    kind: "entities" | "escapes" | "percent" | "quoted" | "header" | "shapes" | "reversed";
};
export interface Fixed {
    text: string;
    steps: Step[];
    /** letters whose second byte was missing and that were put back by what fits best (ف, ح) */
    guessed: number;
    /** what no tool can bring back: runs of ??? and the replacement character */
    lost: number;
}
/** The text as it was, with what had happened to it. No steps means nothing was found to repair. */
export declare function fix(input: string): Fixed;
/** A whole file. What happened is found on the first damaged lines, then undone everywhere at once. */
export declare function fixFile(text: string): Fixed;
/** A file as text: UTF-8 when it is that, and the old Arabic table when it isn't. */
export declare function decodeFile(bytes: Uint8Array): {
    text: string;
    table: "utf-8" | "windows-1256" | "utf-16";
};
/**
 * SQL that repairs a column holding the damaged text, for the mistakes a database can undo by itself.
 * A row changes only when damaging the repaired text again gives back exactly what is stored, so good
 * rows, French ones and rows that are part good and part damaged stay as they are.
 */
export declare function sqlFor(steps: Step[], table: string, column: string): string | null;
/** The other direction, for the examples on the page and the tests: how a text looks after a mistake. */
export declare function garble(text: string, as: Table, from?: "utf8" | "win1256" | "iso6"): string;
export {};
