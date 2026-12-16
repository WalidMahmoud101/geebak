"""Regenerate the iOS data tables from the Android source tree."""
from pathlib import Path
import json, re
root=Path(__file__).resolve().parents[2]
src=root/'app/src/main'
k=src/'java/com/nabd/money'
stock=(k/'data/Stock.kt').read_text()
names=dict(re.findall(r'const val (\w+) = "([^"]+)"', stock))
def values(s): return re.findall(r'"([^"]+)"',s)
catalog={names[key]:values(items) for key,items in re.findall(r'StockCatalog\.(\w+) to listOf\((.*?)\),',(k/'data/CarrefourCatalog.kt').read_text(), re.S)}
for key,items in re.findall(r'^        (\w+) to listOf\((.*?)\),',stock,re.M):
    if key in names and names[key] not in catalog: catalog[names[key]]=values(items)
rules=[dict(category=c,purpose=p,words=values(w)) for c,p,w in re.findall(r'Rule\("([^"]+)", Purpose\.(\w+), listOf\((.*?)\)\)',(k/'agents/Categorizer.kt').read_text(),re.S)]
agents={}
for block in re.split(r'\n        (?:Source|Crypto)Agent\(', (k/'agents/Agents.kt').read_text().split('val sources:')[1])[1:]:
    info=values(block.split('keywords =')[0])
    keywords=re.search(r'keywords = listOf\((.*?)\)',block,re.S)
    if keywords: agents[info[0]]=values(keywords.group(1))
english=json.loads((src/'assets/ui_en.json').read_text())
translations={k:v for k,v in english.items() if '$' not in k and len(k)<70}
print(len(catalog),sum(map(len,catalog.values())), len(rules),len(agents))
assert len(catalog)>=19 and len(rules)==17 and len(agents)>=14
spoken={}
for kind,num,words in re.findall(r'put\(Kind\.(\w+), ([0-9_.]+), (.*?)\)',(k/'agents/ArabicNumbers.kt').read_text()):
    for word in values(words):
        norm=word.translate(str.maketrans('أإآةى','اااهي'))
        spoken[norm]=dict(kind=kind,value=float(num.replace('_','')))
hints=[dict(category=names[key],words=values(items)) for key,items in re.findall(r'(\w+) to listOf\((.*?)\)',stock.split('private val hints:')[1].split('\n    )')[0]) if key in names]
assert len(spoken)>70 and len(hints)>3
out=root/'ios/Geebak/AndroidData.json'
out.write_text(json.dumps(dict(spoken=spoken,hints=hints,catalog=catalog,translations=translations,rules=rules,agents=agents),ensure_ascii=False,indent=1)+'\n')
