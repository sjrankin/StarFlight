"""Builds star designations (Bayer, Flamsteed, HD, HIP) and finds the stars on constellation lines.

Used by tools/trim_data.py so that every star on a constellation line gets a label, even
when it has no common name.
"""
import collections

GREEK = {
    "Alp": "α", "Bet": "β", "Gam": "γ", "Del": "δ", "Eps": "ε", "Zet": "ζ",
    "Eta": "η", "The": "θ", "Iot": "ι", "Kap": "κ", "Lam": "λ", "Mu": "μ",
    "Nu": "ν", "Xi": "ξ", "Omi": "ο", "Pi": "π", "Rho": "ρ", "Sig": "σ",
    "Tau": "τ", "Ups": "υ", "Phi": "φ", "Chi": "χ", "Psi": "ψ", "Ome": "ω",
}

SUPERSCRIPTS = str.maketrans("0123456789", "⁰¹²³⁴⁵⁶⁷⁸⁹")

# IAU abbreviation -> Latin genitive, as used in star names ("α Centauri").
GENITIVE = {
    "And": "Andromedae", "Ant": "Antliae", "Aps": "Apodis", "Aqr": "Aquarii",
    "Aql": "Aquilae", "Ara": "Arae", "Ari": "Arietis", "Aur": "Aurigae",
    "Boo": "Boötis", "Cae": "Caeli", "Cam": "Camelopardalis", "Cnc": "Cancri",
    "CVn": "Canum Venaticorum", "CMa": "Canis Majoris", "CMi": "Canis Minoris",
    "Cap": "Capricorni", "Car": "Carinae", "Cas": "Cassiopeiae", "Cen": "Centauri",
    "Cep": "Cephei", "Cet": "Ceti", "Cha": "Chamaeleontis", "Cir": "Circini",
    "Col": "Columbae", "Com": "Comae Berenices", "CrA": "Coronae Australis",
    "CrB": "Coronae Borealis", "Crv": "Corvi", "Crt": "Crateris", "Cru": "Crucis",
    "Cyg": "Cygni", "Del": "Delphini", "Dor": "Doradus", "Dra": "Draconis",
    "Equ": "Equulei", "Eri": "Eridani", "For": "Fornacis", "Gem": "Geminorum",
    "Gru": "Gruis", "Her": "Herculis", "Hor": "Horologii", "Hya": "Hydrae",
    "Hyi": "Hydri", "Ind": "Indi", "Lac": "Lacertae", "Leo": "Leonis",
    "LMi": "Leonis Minoris", "Lep": "Leporis", "Lib": "Librae", "Lup": "Lupi",
    "Lyn": "Lyncis", "Lyr": "Lyrae", "Men": "Mensae", "Mic": "Microscopii",
    "Mon": "Monocerotis", "Mus": "Muscae", "Nor": "Normae", "Oct": "Octantis",
    "Oph": "Ophiuchi", "Ori": "Orionis", "Pav": "Pavonis", "Peg": "Pegasi",
    "Per": "Persei", "Phe": "Phoenicis", "Pic": "Pictoris", "Psc": "Piscium",
    "PsA": "Piscis Austrini", "Pup": "Puppis", "Pyx": "Pyxidis", "Ret": "Reticuli",
    "Sge": "Sagittae", "Sgr": "Sagittarii", "Sco": "Scorpii", "Scl": "Sculptoris",
    "Sct": "Scuti", "Ser": "Serpentis", "Sex": "Sextantis", "Tau": "Tauri",
    "Tel": "Telescopii", "Tri": "Trianguli", "TrA": "Trianguli Australis",
    "Tuc": "Tucanae", "UMa": "Ursae Majoris", "UMi": "Ursae Minoris",
    "Vel": "Velorum", "Vir": "Virginis", "Vol": "Volantis", "Vul": "Vulpeculae",
}


def bayer_letters(bayer):
    """Turns HYG's "Alp" or "Xi-2" into "α" or "ξ²". Returns "" if unrecognized."""
    letter, _, number = bayer.partition("-")
    symbol = GREEK.get(letter)
    if symbol is None:
        return ""
    return symbol + number.translate(SUPERSCRIPTS)


def designation(row, hip):
    """Best technical name for a star: Bayer, then Flamsteed, then HD, then HIP."""
    constellation = GENITIVE.get(row["con"], "")
    letters = bayer_letters(row["bayer"])
    if letters and constellation:
        return f"{letters} {constellation}"
    if row["flam"] and constellation:
        return f"{row['flam']} {constellation}"
    if row["hd"]:
        return f"HD {row['hd']}"
    return f"HIP {hip}"


def line_stars(constellation_lines, present=None):
    """HIP numbers of every star that a constellation line touches.

    `constellation_lines` is an iterable of "name<TAB>hip hip hip..." strings. If `present`
    is given, a segment with a star missing from it is dropped, as it is when drawn.

    Every such star needs a name, not only the true ends and junctions: from most
    viewpoints a bend or a segment pointing at the camera makes a mid-line star look like an end.
    """
    touched = set()
    for line in constellation_lines:
        _, _, stars = line.rstrip("\n").partition("\t")
        hips = [int(text) for text in stars.split()]
        for first, second in zip(hips, hips[1:]):
            if first != second and (present is None or {first, second} <= present):
                touched.update((first, second))
    return touched
