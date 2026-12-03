"""Economy simulation for Train & Throw Toys for Animals.
Simulates an average player (taps ~3/s with 50 % PERFECT, ~9 s per throw cycle, alternates 60 s gym / 60 s
throwing, buys the best-value upgrade as soon as it is affordable) using the real numbers parsed from
src/shared/Config.luau, and prints when each milestone is reached.

  python tools/econ_sim.py [--minutes 600] [--runs 20]
"""
import re, random, statistics, sys, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CFG = open(os.path.join(ROOT, "src", "shared", "Config.luau"), encoding="utf-8").read()

def num(pattern, default=None):
    m = re.search(pattern, CFG)
    return float(m.group(1)) if m else default

ZONE_LEN = num(r"zoneLength = ([\d.]+)")
BASE_DIST = num(r"baseDist = ([\d.]+)")
POWER_SCALE = num(r"powerScale = ([\d.]+)")
POWER_EXP = num(r"powerExp = ([\d.]+)")
METER_MIN = num(r"meterMin = ([\d.]+)")
ZONE_INCOME = [float(x) for x in re.search(r"ZoneBaseIncome = \{([^}]*)\}", CFG).group(1).split(",")]
RARITY = [(float(w), float(m)) for w, m in re.findall(r'name = "(?:Common|Uncommon|Rare|Epic|Legendary)", weight = ([\d.]+), mult = ([\d.]+)', CFG)]
TOYS = [(float(p), float(mu), float(r), float(l)) for p, mu, r, l in re.findall(r'price = ([\de.]+), mult = ([\d.]+), range = ([\d.]+), luck = ([\d.]+)', CFG)]
GYM = []
for unlock, power, ups in re.findall(r'unlock = ([\de.]+), power = ([\d.]+), upgrade = \{ ([^}]*) \}', CFG):
    GYM.append((float(unlock), float(power), [float(x) for x in ups.split(",")]))
TIER_MULT = num(r"GymTierMult = ([\d.]+)")
PEN0, PENMAX, PENCOST, PENGROW = 4, 20, num(r"firstCost = ([\d.]+)"), num(r"growth = ([\d.]+)")
SIZES = [(float(c), float(m)) for c, m in re.findall(r'\{ name = "\w*", chance = ([\d.]+), mult = ([\d.]+), scale', CFG)]
DECALS = [(float(c), float(m)) for c, m in re.findall(r'\{ name = "\w*", chance = ([\d.]+), mult = ([\d.]+)(?:, color| \})', CFG)]
SELL_SECONDS = num(r"SellSeconds = ([\d.]+)")

def pick(lst):
    x, acc = random.random(), 0
    for c, m in lst:
        acc += c
        if x <= acc:
            return m
    return lst[-1][1]

def roll_income(zone, luck):
    w = [RARITY[r][0] * (luck if r > 0 else 1) for r in range(5)]
    x, acc, tier = random.random() * sum(w), 0, 0
    for r in range(5):
        acc += w[r]
        if x <= acc:
            tier = r
            break
    spread = 1 + 0.15 * random.randint(0, 3) if tier == 0 else 1
    return ZONE_INCOME[zone - 1] * RARITY[tier][1] * spread * pick(SIZES) * pick(DECALS)

def fmt(sec):
    return "never" if sec is None else (f"{sec/60:5.1f} min" if sec < 3600 else f"{sec/3600:5.1f} h")

def run(minutes):
    t, cash, power = 0.0, 0.0, 1.0
    toy, gym, pen = 0, [1, 0, 0, 0], PEN0
    animals, ms = [], {}
    def income():
        return sum(sorted(animals, reverse=True)[:pen])
    def gym_rate():  # power per second of gym time at the best unlocked station
        best = max((GYM[i][1] * TIER_MULT ** (gym[i] - 1)) for i in range(4) if gym[i] > 0)
        return best * 3 * 1.5
    def buy():
        nonlocal cash, toy, pen
        bought = True
        while bought:
            bought = False
            opts = []
            if toy + 1 < len(TOYS):
                opts.append(("toy", TOYS[toy + 1][0]))
            for i in range(4):
                if gym[i] < 5:
                    opts.append((f"gym{i}", GYM[i][0] if gym[i] == 0 else GYM[i][2][gym[i] - 1]))
            if pen < PENMAX:
                opts.append(("pen", PENCOST * PENGROW ** (pen - PEN0)))
            opts.sort(key=lambda o: o[1])
            for name, cost in opts:
                if cash >= cost:
                    cash -= cost
                    if name == "toy":
                        toy += 1
                        ms.setdefault(f"toy {toy + 1}", t)
                    elif name == "pen":
                        pen += 1
                        ms.setdefault(f"pen {pen}", t)
                    else:
                        i = int(name[3])
                        gym[i] += 1
                        ms.setdefault(f"gym {i + 1} tier {gym[i]}", t)
                    bought = True
                    break
    while t < minutes * 60:
        # 60 s gym
        for _ in range(60):
            power += gym_rate()
            cash += income()
            t += 1
        buy()
        # 60 s of throwing (~9 s per throw)
        for _ in range(int(60 / 9)):
            phase = random.uniform(0.55, 1.0)
            q = METER_MIN + (1 - METER_MIN) * phase
            price, mult, rng, luck = TOYS[toy]
            dist = min(rng, BASE_DIST + POWER_SCALE * (power * mult) ** POWER_EXP) * q
            zone = min(len(ZONE_INCOME), int(dist // ZONE_LEN) + 1)
            ms.setdefault(f"zone {zone}", t)
            depth = (dist - (zone - 1) * ZONE_LEN) / ZONE_LEN
            animals.append(roll_income(zone, luck * (1 + 0.5 * depth)))
            if len(animals) > 150:  # sell shack: sell the worst
                animals.sort(reverse=True)
                cash += sum(animals[pen:]) * SELL_SECONDS * 0.5
                animals = animals[:pen]
            cash += income() * 9
            t += 9
        buy()
    return ms, income(), power

def main():
    minutes = int(sys.argv[sys.argv.index("--minutes") + 1]) if "--minutes" in sys.argv else 600
    runs = int(sys.argv[sys.argv.index("--runs") + 1]) if "--runs" in sys.argv else 20
    results = [run(minutes) for _ in range(runs)]
    keys = sorted({k for r in results for k in r[0]}, key=lambda k: statistics.median([r[0].get(k, 1e12) for r in results]))
    print(f"median over {runs} runs, {minutes} min each")
    for k in keys:
        times = [r[0][k] for r in results if k in r[0]]
        reached = len(times)
        print(f"  {k:<22} {fmt(statistics.median(times))}   ({reached}/{runs} runs)")
    print(f"  final income  {statistics.median([r[1] for r in results]):,.0f}/s   power {statistics.median([r[2] for r in results]):,.0f}")

if __name__ == "__main__":
    main()
