import random
from faker import Faker

random.seed(2026)
fake_el = Faker('el_GR')
fake_en = Faker('en_US')
fake_jp = Faker('ja_JP')
fake_fr = Faker('fr_FR')
Faker.seed(2026)

import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data.sql")

def esc(s):
    
    if s is None:
        return 'NULL'
    return "'" + str(s).replace("'", "''") + "'"

lines = []
def emit(sql):
    lines.append(sql)

emit("-- =====================================================================")
emit("--  ComicDom Festival Database -- Δεδομένα (Ερώτημα 1.α)")
emit("--  Παράχθηκαν με Python + Faker (βλ. generate_data.py) -- UTF-8")
emit("-- =====================================================================")
emit("SET client_encoding = 'UTF8';")
emit("")

# ---------------------------------------------------------------------
# 1. GENRES (ομάδες τέχνης) -- σταθερή λίστα + παραλλαγές γραφής 'manga'
# ---------------------------------------------------------------------
genres = [
    ("Πορτρέτα", "Έργα που απεικονίζουν πρόσωπα και χαρακτήρες σε στατική στάση"),
    ("Manga", "Ιαπωνικά κόμικς με χαρακτηριστικό καλλιτεχνικό στυλ"),
    ("manga Shoujo", "Ιαπωνικά κόμικς με θεματολογία στραμμένη σε νεανικό κοινό"),
    ("Shounen MANGA", "Ιαπωνικά κόμικς δράσης για νεαρό αντρικό κοινό"),
    ("Superhero Comics", "Αμερικανικά κόμικς με υπερήρωες"),
    ("Bande Dessinée", "Κλασικά ευρωπαϊκά (γαλλο-βελγικά) κόμικς"),
    ("Εναλλακτικά", "Ανεξάρτητες παραγωγές εκτός κυρίαρχου ρεύματος"),
    ("Αυτοεκδόσεις", "Έργα που εξέδωσαν οι ίδιοι οι δημιουργοί τους"),
    ("Graphic Novels", "Αφηγηματικά εικονογραφημένα μυθιστορήματα μεγάλης έκτασης"),
    ("Webtoons", "Ψηφιακά κόμικς σε μορφή κάθετου scroll"),
    ("Animation Art", "Έργα εμπνευσμένα ή προερχόμενα από κινούμενα σχέδια"),
    ("Fantasy Illustration", "Εικονογραφήσεις φανταστικών κόσμων και πλασμάτων"),
    ("Sci-Fi Comics", "Κόμικς επιστημονικής φαντασίας"),
    ("Noir Comics", "Κόμικς με σκοτεινή, νουάρ αισθητική"),
    ("Mangaka Spotlight", "Αφιέρωμα σε ανερχόμενους Ιάπωνες δημιουργούς (mangaka)"),
]

EMPTY_GENRES_IDX = {13, 14}  

emit("-- ---- ΟΜΑΔΕΣ ΤΕΧΝΗΣ (genres) ----")
for i, (name, desc) in enumerate(genres, start=1):
    emit(f"INSERT INTO genres (genre_id, name, description) VALUES ({i}, {esc(name)}, {esc(desc)});")
emit("SELECT setval('genres_genre_id_seq', (SELECT MAX(genre_id) FROM genres));")
emit("")

manga_genre_ids = [i for i, (name, _) in enumerate(genres, start=1) if 'manga' in name.lower()]

nonempty_genre_ids = [i for i in range(1, len(genres) + 1) if i not in EMPTY_GENRES_IDX]

# ---------------------------------------------------------------------
# 2. ARTISTS (καλλιτέχνες) 
# ---------------------------------------------------------------------
ART_STYLES = [g[0] for g in genres]  
ART_TYPES = ['comics', 'εικονογράφηση', 'graphic novel', 'animation', 'concept art', 'webtoon']

N_ARTISTS = 60
artist_names = set()
artists = [] 
fakers_cycle = [fake_el, fake_en, fake_jp, fake_fr]

aid = 1
while len(artists) < N_ARTISTS:
    fk = fakers_cycle[len(artists) % len(fakers_cycle)]
    name = fk.name()
    if name in artist_names:
        continue
    artist_names.add(name)
    birthplace = fk.city()
    age = random.randint(20, 78)
    style = random.choice(ART_STYLES)
    artists.append((aid, name, birthplace, age, style))
    aid += 1


target_empty_genre_name = genres[13][0]  
spotlight_artist_id = artists[0][0]
artists[0] = (artists[0][0], artists[0][1], artists[0][2], artists[0][3], target_empty_genre_name)

emit("-- ---- ΚΑΛΛΙΤΕΧΝΕΣ (artists) ----")
for (i, name, birthplace, age, style) in artists:
    emit(f"INSERT INTO artists (artist_id, name, birthplace, age, art_style) VALUES "
         f"({i}, {esc(name)}, {esc(birthplace)}, {age}, {esc(style)});")
emit("SELECT setval('artists_artist_id_seq', (SELECT MAX(artist_id) FROM artists));")
emit("")

# ---------------------------------------------------------------------
# 3. ARTWORKS (έργα τέχνης)
# ---------------------------------------------------------------------
N_ARTWORKS = 320
artworks = []  
title_set = set()

def make_title(fk):
    base = fk.catch_phrase() if hasattr(fk, 'catch_phrase') else fk.sentence(nb_words=3)
    return base.rstrip('.')

wid = 1
while len(artworks) < N_ARTWORKS:
    artist = random.choice(artists)
    fk = fakers_cycle[artist[0] % len(fakers_cycle)]
    title = make_title(fk)
    if title in title_set:
        title = f"{title} #{wid}"
    title_set.add(title)
    year = random.randint(max(1990, 2026 - artist[3] + 18), 2026)
    art_type = random.choice(ART_TYPES)
    price = round(random.uniform(50, 9000), 2)
    artworks.append((wid, title, artist[0], year, art_type, price))
    wid += 1


scenario_artists_2d = [a[0] for a in artists[1:6]]
idx = 0
for a_id in scenario_artists_2d:
    types_needed = random.sample(ART_TYPES, 3)
    my_artworks_idx = [k for k, w in enumerate(artworks) if w[2] == a_id]
    for t, k in zip(types_needed, my_artworks_idx[:3]):
        w = artworks[k]
        artworks[k] = (w[0], w[1], w[2], w[3], t, w[4]) if False else (w[0], w[1], w[2], w[3], t, w[5])
    idx += 1

emit("-- ---- ΕΡΓΑ ΤΕΧΝΗΣ (artworks) ----")
for (i, title, artist_id, year, art_type, price) in artworks:
    emit(f"INSERT INTO artworks (artwork_id, title, artist_id, creation_year, art_type, price) VALUES "
         f"({i}, {esc(title)}, {artist_id}, {year}, {esc(art_type)}, {price});")
emit("SELECT setval('artworks_artwork_id_seq', (SELECT MAX(artwork_id) FROM artworks));")
emit("")

# ---------------------------------------------------------------------
# 4. ARTWORK_GENRES 
# ---------------------------------------------------------------------
emit("-- ---- ΣΥΝΔΕΣΗ ΕΡΓΩΝ - ΟΜΑΔΩΝ (artwork_genres) ----")
artwork_genre_pairs = set()
for (i, title, artist_id, year, art_type, price) in artworks:
    k = random.randint(1, 3)
    chosen = random.sample(nonempty_genre_ids, k)
    for g in chosen:
        artwork_genre_pairs.add((i, g))


for a_id in scenario_artists_2d:
    my_idx = [k for k, w in enumerate(artworks) if w[2] == a_id]
    if my_idx:
        chosen_artwork = artworks[my_idx[0]][0]
        g = random.choice(manga_genre_ids)
        artwork_genre_pairs.add((chosen_artwork, g))

for (artwork_id, genre_id) in sorted(artwork_genre_pairs):
    emit(f"INSERT INTO artwork_genres (artwork_id, genre_id) VALUES ({artwork_id}, {genre_id});")
emit("")

# ---------------------------------------------------------------------
# 5. CUSTOMERS (πελάτες) -- το total_spent θα υπολογιστεί ΑΠΟ τις αγορές
# ---------------------------------------------------------------------
N_CUSTOMERS = 220
customers = []  
cust_names = set()
cid = 1
while len(customers) < N_CUSTOMERS:
    fk = fakers_cycle[len(customers) % len(fakers_cycle)]
    name = fk.name()
    if name in cust_names or name in artist_names:
        continue
    cust_names.add(name)
    address = fk.address().replace("\n", ", ")
    customers.append((cid, name, address))
    cid += 1

emit("-- ---- ΠΕΛΑΤΕΣ (customers) -- αρχικοποιούνται με total_spent = 0 ----")
emit("-- Το συνολικό ποσό ενημερώνεται ΑΥΤΟΜΑΤΑ από το trigger όταν εισαχθούν οι αγορές (purchases)")
for (i, name, address) in customers:
    emit(f"INSERT INTO customers (customer_id, name, address, total_spent, is_sponsor) VALUES "
         f"({i}, {esc(name)}, {esc(address)}, 0, FALSE);")
emit("SELECT setval('customers_customer_id_seq', (SELECT MAX(customer_id) FROM customers));")
emit("")

# ---------------------------------------------------------------------
# 6. CUSTOMER_ARTIST_PREFERENCES &  7. CUSTOMER_GENRE_PREFERENCES
# ---------------------------------------------------------------------
emit("-- ---- ΠΡΟΤΙΜΗΣΕΙΣ ΠΕΛΑΤΩΝ ΓΙΑ ΚΑΛΛΙΤΕΧΝΕΣ (customer_artist_preferences) ----")

artist_ids_all = [a[0] for a in artists]
genre_ids_all = [g[0] for g in range(0, 0)] or [i for i in range(1, len(genres) + 1)]

cust_artist_pref = {}   
cust_genre_pref = {}    


fans_of_spotlight = random.sample([c[0] for c in customers], 14)
for cust_id in fans_of_spotlight:
    cust_artist_pref.setdefault(cust_id, set()).add(spotlight_artist_id)

manga_fans = random.sample([c[0] for c in customers], 3)
for cust_id in manga_fans:
    cust_genre_pref.setdefault(cust_id, set()).update(manga_genre_ids)

no_artist_pref_customers = random.sample(
    [c[0] for c in customers if c[0] not in cust_artist_pref], 6)
for cust_id in no_artist_pref_customers:
    cust_artist_pref[cust_id] = set()  # ρητά κενό
    cust_genre_pref.setdefault(cust_id, set()).update(
        random.sample(genre_ids_all, random.randint(1, 4)))

for c in customers:
    cust_id = c[0]
    if cust_id not in cust_artist_pref:
        k = random.randint(0, 5)
        cust_artist_pref[cust_id] = set(random.sample(artist_ids_all, k)) if k else set()
    if cust_id not in cust_genre_pref:
        k = random.randint(0, 4)
        cust_genre_pref[cust_id] = set(random.sample(genre_ids_all, k)) if k else set()

for cust_id in sorted(cust_artist_pref):
    for artist_id in sorted(cust_artist_pref[cust_id]):
        emit(f"INSERT INTO customer_artist_preferences (customer_id, artist_id) VALUES ({cust_id}, {artist_id});")
emit("")
emit("-- ---- ΠΡΟΤΙΜΗΣΕΙΣ ΠΕΛΑΤΩΝ ΓΙΑ ΟΜΑΔΕΣ ΤΕΧΝΗΣ (customer_genre_preferences) ----")
for cust_id in sorted(cust_genre_pref):
    for genre_id in sorted(cust_genre_pref[cust_id]):
        emit(f"INSERT INTO customer_genre_preferences (customer_id, genre_id) VALUES ({cust_id}, {genre_id});")
emit("")

# ---------------------------------------------------------------------
# 8. PURCHASES (αγορές) 
# ---------------------------------------------------------------------
emit("-- ---- ΑΓΟΡΕΣ (purchases) ----")
emit("-- Κάθε εγγραφή ενεργοποιεί το trigger trg_purchase_update (Ερώτημα 3.1):")
emit("--   ενημερώνει το customers.total_spent και -ενδεχομένως- αναθέτει τίτλο 'Χορηγός'")
emit("")

price_of = {w[0]: w[5] for w in artworks}
purchase_rows = []  
sold_ids = set()

fans_with_prefs = [cid for cid, prefs in cust_artist_pref.items() if prefs and cid not in
                   set(no_artist_pref_customers)]
chosen_for_3_2 = random.sample(fans_with_prefs, min(30, len(fans_with_prefs)))

reserved_unsold_ids = set()
for cust_id in chosen_for_3_2:
    preferred = cust_artist_pref[cust_id]
    works_of_preferred = [w[0] for w in artworks if w[2] in preferred]
    random.shuffle(works_of_preferred)
    
    reserved_unsold_ids.update(works_of_preferred[:random.randint(1, 3)])

available_pool = [w[0] for w in artworks if w[0] not in reserved_unsold_ids]
random.shuffle(available_pool)
pointer = 0

def take_artworks(n, prefer_artist_ids=None):
    
    global pointer
    chosen = []
    if prefer_artist_ids:
        candidates = [w[0] for w in artworks
                      if w[2] in prefer_artist_ids
                      and w[0] not in reserved_unsold_ids
                      and w[0] not in sold_ids
                      and w[0] not in chosen]
        chosen.extend(candidates[:n])
    while len(chosen) < n and pointer < len(available_pool):
        cand = available_pool[pointer]
        pointer += 1
        if cand not in chosen and cand not in sold_ids:
            chosen.append(cand)
    for c in chosen:
        sold_ids.add(c)
    return chosen

big_spenders = random.sample([c[0] for c in customers
                              if c[0] not in no_artist_pref_customers and c[0] not in chosen_for_3_2], 4)
for cust_id in big_spenders:
    n = random.randint(16, 24)
    for art_id in take_artworks(n):
        purchase_rows.append((art_id, cust_id, price_of[art_id]))

for cust_id in manga_fans:
    n = random.randint(9, 15)
    for art_id in take_artworks(n):
        purchase_rows.append((art_id, cust_id, price_of[art_id]))

for cust_id in no_artist_pref_customers:
    n = random.randint(13, 19)
    for art_id in take_artworks(n):
        purchase_rows.append((art_id, cust_id, price_of[art_id]))

for cust_id in chosen_for_3_2:
    n = random.randint(5, 9)
    preferred = cust_artist_pref[cust_id]
    for art_id in take_artworks(n, prefer_artist_ids=preferred):
        purchase_rows.append((art_id, cust_id, price_of[art_id]))


remaining_customers = [c[0] for c in customers if c[0] not in
                       set(big_spenders) | set(manga_fans) | set(no_artist_pref_customers) | set(chosen_for_3_2)]
for cust_id in remaining_customers:
    if random.random() < 0.5:
        n = random.randint(1, 5)
        got = take_artworks(n)
        for art_id in got:
            purchase_rows.append((art_id, cust_id, price_of[art_id]))

random.shuffle(purchase_rows)
for k, (art_id, cust_id, price) in enumerate(purchase_rows, start=1):
    emit(f"INSERT INTO purchases (purchase_id, artwork_id, customer_id, purchase_price, purchase_date) VALUES "
         f"({k}, {art_id}, {cust_id}, {price}, TIMESTAMP '2025-09-01' + ({k} || ' hours')::interval);")
emit("SELECT setval('purchases_purchase_id_seq', (SELECT MAX(purchase_id) FROM purchases));")
emit("")
emit("-- ΣΗΜΕΙΩΣΗ: το πεδίο customers.total_spent ΔΕΝ γεμίζει εδώ με στατικές τιμές --")
emit("-- υπολογίζεται αυτόματα, γραμμή προς γραμμή, από το trigger 'trg_purchase_update'")
emit("-- καθώς εκτελούνται οι παραπάνω INSERT στον πίνακα purchases (βλ. 03_triggers_cursors.sql).")
emit("")

with open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print(f"Γράφτηκαν {len(lines)} γραμμές SQL στο {OUT}")
print(f"  artists={len(artists)}  artworks={len(artworks)}  customers={len(customers)}  purchases={len(purchase_rows)}")
print(f"  manga genre ids = {manga_genre_ids}")
print(f"  empty genre ids = {sorted(EMPTY_GENRES_IDX)} -> {[genres[i-1][0] for i in sorted(EMPTY_GENRES_IDX)]}")
print(f"  spotlight artist (id={spotlight_artist_id}) art_style='{target_empty_genre_name}' fans={len(fans_of_spotlight)}")
print(f"  manga_fans customer ids = {manga_fans}")
print(f"  no_artist_pref_customers = {no_artist_pref_customers}")
print(f"  big_spenders (>100k target) = {big_spenders}")
print(f"  reserved unsold artworks = {len(reserved_unsold_ids)} / sold = {len(sold_ids)} / total = {len(artworks)}")
print(f"  chosen_for_3_2 customers = {len(chosen_for_3_2)}")
