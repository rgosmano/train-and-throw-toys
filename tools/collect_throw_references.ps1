$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '../references/online-2026-11-19'
New-Item -ItemType Directory -Path $root -Force | Out-Null
$records = [System.Collections.Generic.List[object]]::new()
$games = @(
    @{slug='01-throw-food-for-animals'; place='120219252362013'; universe='10766972131'; focus='Primary reference: food throws, animal collection, pens, training and biome progression'},
    @{slug='02-throw-a-seed'; place='129081220403721'; focus='Close loop comparison: throw distance, plant collection and income garden'},
    @{slug='03-throw-key-for-cars'; universe='10773711031'; focus='Close loop comparison: throwable keys, collectible cars and parking plots'},
    @{slug='04-throw-an-egg'; place='106842241427357'; focus='Variation: hatch pets and bring them safely past guarding animals'},
    @{slug='05-throw-a-football'; place='125942529011157'; focus='Football-specific comparison: throwing, team collection and sports presentation'},
    @{slug='06-throw-a-coin'; place='115681808123944'; focus='Adjacent throw/collection reference; availability can vary'},
    @{slug='07-throw-a-lucky-block'; place='84639737240561'; focus='Adjacent throw-and-reveal presentation'},
    @{slug='08-throw-snacks-for-monsters'; place='90569976198197'; focus='Close loop comparison: snack throws, creature collection and pens'},
    @{slug='09-throw-sim'; place='72317742022391'; focus='Adjacent distance progression: lanes, balls and world themes'}
)
function Save-Image($slug, $name, $url, $page, $kind, $caption) {
    $dir=Join-Path $root $slug
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $dest=Join-Path $dir $name
    if (!(Test-Path -LiteralPath $dest)) { Invoke-WebRequest -Uri $url -OutFile $dest -TimeoutSec 45 }
    $records.Add([pscustomobject]@{file="$slug/$name";game=$slug;kind=$kind;caption=$caption;source_page=$page;image_url=$url;retrieved='2026-11-19'})
}
foreach ($g in $games) {
    try {
        if (!$g.universe) { $g.universe=(Invoke-RestMethod "https://apis.roblox.com/universes/v1/places/$($g.place)/universe").universeId }
        $meta=(Invoke-RestMethod "https://games.roblox.com/v1/games?universeIds=$($g.universe)").data[0]
        $g.place=[string]$meta.rootPlaceId
        $g.title=$meta.name
        $g.creator=$meta.creator.name
        $g.page="https://www.roblox.com/games/$($g.place)"
        $dir=Join-Path $root $g.slug
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $meta | ConvertTo-Json -Depth 15 | Set-Content (Join-Path $dir 'roblox-metadata.json') -Encoding utf8
        $icon=(Invoke-RestMethod "https://thumbnails.roblox.com/v1/games/icons?universeIds=$($g.universe)&returnPolicy=PlaceHolder&size=512x512&format=Png&isCircular=false").data[0]
        if ($icon.state -eq 'Completed') { Save-Image $g.slug 'official-icon.png' $icon.imageUrl $g.page 'Official icon' $g.title }
        $thumbs=(Invoke-RestMethod "https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=$($g.universe)&countPerUniverse=10&defaults=false&size=768x432&format=Png&isCircular=false").data[0].thumbnails
        $i=0
        foreach ($t in $thumbs) { if ($t.state -eq 'Completed') { $i++; Save-Image $g.slug ('official-thumbnail-{0:D2}.png' -f $i) $t.imageUrl $g.page 'Official promotional thumbnail' "$($g.title) - promotional image $i; not verified gameplay" } }
        Write-Output "$($g.slug): icon + $i thumbnails"
    } catch { $g.error=$_.Exception.Message; Write-Output "$($g.slug): $($g.error)" }
}
$article='https://allthings.how/throw-food-for-animals-next-update/'
$html=(Invoke-WebRequest $article).Content
$i=0
foreach ($match in [regex]::Matches($html,'<img[^>]+>')) {
    $tag=$match.Value
    $url=[regex]::Match($tag,'\bsrc="([^"]+)"').Groups[1].Value
    $alt=[System.Net.WebUtility]::HtmlDecode([regex]::Match($tag,'\balt="([^"]*)"').Groups[1].Value)
    if ($url -match 'throw-food-for-animals-next-update-8539682165(?:-\d+)?\.webp$' -and $alt -and $i -lt 12) {
        $i++
        Save-Image '01-throw-food-for-animals' ('gameplay-{0:D2}.webp' -f $i) $url $article 'Published gameplay screenshot' $alt
    }
}
$press='https://throwsimulator.com/about'
foreach ($path in @('worlds/w1','worlds/w8','worlds/w11','worlds/w15','gameplay/lane','ui/golden-machine')) {
    Save-Image '09-throw-sim' ($path.Replace('/','-')+'.jpg') "https://throwsimulator.com/img/$path-960.jpg" $press 'Developer press-kit screenshot' "Throw Sim: $path"
}
$records | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $root 'sources.json') -Encoding utf8
$games | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $root 'games.json') -Encoding utf8
$enc=[System.Net.WebUtility]
$cards=foreach ($r in $records) {
    $caption=$enc::HtmlEncode($r.caption)
    "<figure><a href='$($r.file)'><img loading='lazy' src='$($r.file)' alt='$caption'></a><figcaption><b>$($r.game)</b><br>$($r.kind)<br>$caption<br><a href='$($r.source_page)'>Source</a></figcaption></figure>"
}
$page=@"
<!doctype html><html lang="en"><meta charset="utf-8"><title>Roblox throw-game references</title>
<style>body{background:#14191f;color:#edf2f7;font:16px system-ui;margin:32px}h1{margin-bottom:8px}p{max-width:1000px;color:#b9c5d2}main{display:grid;grid-template-columns:repeat(auto-fit,minmax(330px,1fr));gap:18px}figure{margin:0;background:#222b35;border-radius:12px;overflow:hidden}img{width:100%;height:240px;object-fit:contain;background:#10151b}figcaption{padding:14px;line-height:1.5;font-size:13px}a{color:#8dd5ff}</style>
<h1>Roblox throw-game reference library</h1><p>Collected November 19, 2026. Official promotional artwork is labeled separately from published gameplay screenshots. Images are visual research references, not reusable game assets. Click an image for its full-size local file. Source URLs and metadata are in sources.json and games.json.</p>
<main>$($cards -join "`n")</main></html>
"@
$page | Set-Content (Join-Path $root 'index.html') -Encoding utf8
Write-Output "Saved $($records.Count) images to $root"
