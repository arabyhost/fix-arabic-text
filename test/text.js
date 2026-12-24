// Every kind of damage, made with the same tables and undone again, and text that must stay as it is.
import { decodeFile, fix, fixFile, garble } from "../index.js";
const T=["السلام عليكم","أحمد على 010 فاتورة رقم ٢٥ — شكرًا","الشركة المتحدة للتجارة، القاهرة (مصر)","مرحبًا بك في متجرنا! السعر 250 ج.م","فقط، ثم حفظ الملف؟","صفحة","لا إله إلا الله","محمد","تم الدفع: 1,250.50 EGP order #4512","اسم العميل;المدينة\nسارة;الإسكندرية\nخالد;طنطا","Hello أهلا world","گلستان پدر چای"];
let bad=0,n=0; const eq=(a,b,m)=>{n++; if(a!==b){bad++; console.log("FAIL",m,"\n  want",JSON.stringify(b),"\n  got ",JSON.stringify(a))}};
for(const t of T){
  for(const as of ["win1252","win1256","mac","dos437","dos850","dos720"]){
    const g=garble(t,as); const r=fix(g); eq(r.text,t,`utf8 as ${as}: ${g.slice(0,40)}`);
    if(as==="win1252"||as==="win1256"){ const g2=garble(g,as); eq(fix(g2).text,t,`twice ${as}`); const g3=garble(g,"win1252"); eq(fix(g3).text,t,`mix ${as}+1252`);}
  }
  if(!/[—چپگ]/.test(t)) for(const from of ["win1256","iso6"]) for(const as of ["win1252","mac"]){ const g=garble(t,as,from); if(from==="iso6"&&(t.length<8||/\?/.test(g)&&!/\?/.test(t)||/\0/.test(g))) continue; eq(fix(g).text,t,`${from} as ${as}: ${g.slice(0,40)}`)}
  eq(fix(t).text,t,"untouched"); eq(fix(t).steps.length,0,"no steps "+t);
  eq(fix(JSON.stringify(t).slice(1,-1).replace(/[\u0080-\uffff]/g,c=>"\\u"+c.charCodeAt(0).toString(16).padStart(4,"0"))).text,t,"json");
  eq(fix([...t].map(c=>c>"\x7f"?`&#${c.codePointAt(0)};`:c).join("")).text,t,"entity"); eq(fix([...t].map(c=>c>"\x7f"?`&#x${c.codePointAt(0).toString(16)};`:c).join("")).text,t,"hex entity");
  eq(fix(encodeURIComponent(t)).text,t,"percent");
}
for(const t of ["Café résumé à Paris","El niño está aquí","Ünïcödé","naïve façade déjà vu","€ 25 – “quote”","Привет мир","שלום","日本語","","123","المقاس ط، واللون ظ؟","قطر؟ خط، حظ© فقط«","© ArabyHost™ 2026 ®"]) { const r=fix(t); eq(r.text,t,"leave alone"); }
// lost second byte
for(const [g,w] of [["ÙØ§ØªÙˆØ±Ø©","فاتورة"],["Ø£Ø­Ù…Ø¯","أحمد"],["Ø£Ø­Ù…Ø¯".replace("\u00ad",""),"أحمد"],["ÇáÓáÇã Úáíßã æ ÑÍãÉ Çááå","السلام عليكم و رحمة الله"],["ﻣﺤﻤﺪ","محمد"],["ﺪﻤﺤﻣ","محمد"],["=?utf-8?B?"+Buffer.from("مرحبا بك").toString("base64")+"?=","مرحبا بك"],["=D8=A3=D8=AD=D9=85=D8=AF","أحمد"],["ﻢﻜﻴﻠﻋ ﻡﻼﺴﻟﺍ","السلام عليكم"],["Ø¹","ع"],["ةبتكملا ىلإ بهذ","ذهب إلى المكتبة"],["(ةرهاقلا) 2026 ةنس يف رصم","مصر في سنة 2026 (القاهرة)"],["Ø§Ù„Ø³Ø¹Ø± 5Ø¬","السعر 5ج"],["سليم جدا Ø£Ø­Ù…Ø¯","سليم جدا أحمد"]]) eq(fix(g).text,w,g);
{ const x=("سارة,القاهرة,250\nplain,row,1\nCafé,Paris,2\n").repeat(4000); const t0=Date.now(); eq(fixFile(garble(x,"win1256")).text===x,true,"file 1256"); eq(fixFile(garble(x,"win1252")).text===x,true,"file 1252"); console.log("two files of",x.length,"characters:",Date.now()-t0,"ms"); }
eq(decodeFile(new Uint8Array([0xC7,0xE1,0xD3,0xE1,0xC7,0xE3])).text,"السلام","1256 file"); eq(decodeFile(new TextEncoder().encode("السلام")).table,"utf-8","utf8 file");
eq(fix("????").lost,1,"lost ????"); eq(fix("محم\uFFFDد").lost,1,"lost sign");
// The other languages written in Arabic letters, and signs that are typed on purpose.
for (const x of ["پژوهش‌های گفتمان چاپ شد", "گزارش سال ۱۴۰۲", "یہ ایک کتاب ہے", "بڑے لوگ", "هەولێر پایتەختی هەرێمی کوردستانە", "كڭ توركچه‌سی", "﴿آية﴾ ٪١٠", "قال ﷺ", "كتاب ﷲ ﷻ", "﷽"]) {
  eq(fix(x).text, x, "left alone " + x);
  for (const as of ["win1252", "win1256", "mac", "dos437"]) eq(fix(garble("نص " + x, as)).text, "نص " + x, as + " " + x);
}
eq(fix("ﻪﯿﻠﻋ ﷲ ﻰﻠﺻ").text, "صلى الله علیه", "a PDF line with one-sign words");
eq(fix("۱۴۰۲ لﺎﺳ شراﺰﮔ").text, "گزارش سال ۱۴۰۲", "Persian numbers in a PDF line");
console.log(n+" checks, "+bad+" wrong");
process.exitCode = bad ? 1 : 0;
