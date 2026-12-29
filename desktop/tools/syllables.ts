// Generate Vietnamese spelling candidates, including modern and legacy tone positions.
// Only the resulting pronunciation table is needed by the Windows runtime.
const initials = "b c ch d đ g gh gi h k kh l m n ng ngh nh p ph q qu r s t th tr v x".split(" ");
const finals = `
a ac ach ai am an ang anh ao ap at au ay
ă ăc ăm ăn ăng ăp ăt âm â âc ân âng âp ât âu ây
e ec em en eng eo ep et ê êch êm ên ênh êp êt êu
i ia ich im in inh ip it iu iêc iêm iên iêng iêp iêt iêu
o oa oac oach oai oam oan oang oanh oao oap oat oay oăc oăm oăn oăng oăt
oc oe oen oeo oet oi om on ong op ot ô ôc ôi ôm ôn ông ôp ôt ơ ơi ơm ơn ơp ơt
u ua uân uâng uât uây uc uê uêch uên uênh uêt ui um un ung uôc uôi uôm uôn uông uôt uơ up ut
uy uya uych uyên uyêt uyn uynh uyp uyt uyu
ư ưa ưc ưi ưm ưn ưng ươc ươi ươm ươn ương ươp ươt ươu ưt ưu
y yêm yên yêng yêt yêu
`.trim().split(/\s+/);
const words = new Set<string>();
for (const onset of ["", ...initials]) {
  for (const rhyme of finals) {
    const word = onset + rhyme;
    words.add(word);
    for (let i = 0; i < rhyme.length; i++) {
      if (!"aăâeêioôơuưy".includes(rhyme[i])) continue;
      const tones = /[ctp]$|ch$/.test(rhyme) ? "\u0301\u0323" : "\u0300\u0301\u0309\u0303\u0323";
      for (const mark of tones)
        words.add((onset + rhyme.slice(0, i + 1) + mark + rhyme.slice(i + 1)).normalize("NFC"));
    }
  }
}
for (const letter of "abcdefghijklmnopqrstuvwxyzđ") words.add(letter);
console.log([...words].sort().join("\n"));
