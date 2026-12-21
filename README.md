# Watch Arcade Ultra — v3.8

Natywny projekt SwiftUI na iPhone'a i Apple Watch (w szczególności SE 2 40 mm).
44 autorskie implementacje minigier, polskie menu, ciemny motyw, brak reklam,
zakupów za pieniądze, konta w grze i połączeń sieciowych. Gra działa
offline po zainstalowaniu i poprawnym podpisaniu. Rekordy, monety oraz
odblokowane motywy są zapisywane lokalnie przez UserDefaults; iPhone ma własną
kopię wszystkich gier, a zapisy obu urządzeń są niezależne.

**Status:** kod źródłowy i automatyzacja kompilacji, nie gotowa aplikacja
podpisana przez Apple. Nie uruchomiono kompilatora Xcode ani testu na fizycznym
SE 2 w środowisku przygotowania projektu. Workflow wykona kompilację i testy
logiki po wrzuceniu projektu do GitHuba. WatchBridge jest eksperymentalny;
nie potwierdzono zgodności z Twoimi wersjami iOS/watchOS ani obsługi tego
konkretnego IPA. Nie kupuj członkostwa tylko na podstawie tej instrukcji.

## Nowość 3.8 – poprawka grywalności dla 40 mm
- Podczas rundy chowany jest systemowy pasek nawigacji; Pauza lub Wróć przywracają wyjście do menu.
- Plansze wypełniają dostępny prostokąt, a dotyk jest przeliczany z jego rzeczywistych wymiarów.
- City Rush i BlockCraft mają osobne kompaktowe paski sterowania, bez zasłaniania środka mapy. City Rush startuje zatrzymany; dotknięcie mapy rusza.
- Snake startuje po pierwszym geście, przyjmuje szybkie przesunięcia od 8 pt i jest wolniejszy na początku; gry akcji czekają na pierwszy ruch tam, gdzie jest to potrzebne.
- Turbo Drift, Ping Pong i inne gry ze sterowaniem ciągłym reagują podczas przesuwania palca.
- Zgłoszenie użytkownika potwierdziło uruchomienie wersji 3.7 na fizycznym SE 2; grywalność 3.8 wymaga testu urządzenia.

## Nowość 3.7 – przebudowana oprawa wszystkich 44 gier

- Nowy kompaktowy katalog: własna paleta każdego tytułu, karty gier,
  czytelne rekordy, skróty do czujników, korony i Wrist Lab.
- Wspólny motyw ArcadeVisuals: ekrany startowe i wyników, większe
  przyciski głównych akcji, kontrastowe HUD-y i obramowania plansz.
- 15 gier akcji: zróżnicowane tła, cieniowane samochody, statki,
  postacie, kryształy, boiska, metro, łowisko i krajobrazy.
- 7 gier taktycznych: głębia bloków, kontrastowe znaczniki, nowe
  detale węża, kamieni, wież, lochów i plansz liczbowych.
- City Rush: detale ulic i dachów, parki, szyby i karoserie aut,
  animowany marker celu. BlockCraft: podświetlone krawędzie brył,
  cienie, animowane refleksy wody i detale roślin.
- 12 gier dodatkowych: szklane probówki, warstwowe karty,
  stylizowane pionki, kamienne labirynty, neonowy Breakout i bilard.
- 4 gry na zegarek: metaliczna tarcza sejfu, krajobraz lądownika,
  przestrzenne bloki wieży i kolorowe karty sekwencji.
- 4 gry z czujnikami: czytelny sygnał pojedynku, kontrastowy panel
  Zimnego serca, podziałki sonaru i rozbudowana grafika stwora.
- Wrist Lab: odświeżone tła, pierścienie i rdzenie efektów.
  Gameplay, zasady, identyfikatory rekordów i zapisy zostają zachowane.
  Renderowanie nadal jest natywne i offline. Wprowadzono umiarkowaną
  liczbę gradientów i drobnych detali bez ciężkich animowanych tekstur
  czy dodatkowych strumieni wideo. Płynność, faktyczna czytelność
  i pobór energii wymagają testów fizycznych.

Nie uruchomiono tej wersji w Xcode ani symulatorze. Sprawdzono tylko
strukturę plików projektu, kompletność pokrycia renderów i archiwum.

## Nowość 3.6 – Gry z czujnikami

- Pojedynek (refleks): czekaj na losowy sygnał wibracji i zielony ekran,
  a następnie stuknij. Opcjonalny CoreMotion sprawdza nieduże uniesienie
  przez zmianę orientacji nadgarstka po kalibracji. Przedwczesny ruch lub
  dotyk oznacza falstart. Nie jest to realistyczna symulacja broni.
  Pomiar reakcji ma rozdzielczość około 50 ms, nie laboratoryjną.
- Zimne serce: fikcyjny panel z kodem kolorów, pięć poziomów.
  Domyślnie działa bez pulsu. Opcjonalny HealthKit czyta ostatni zapis
  (maksymalnie sprzed 120 sekund), a wzrost wobec pierwszego odczytu
  zwiększa tempo najwyżej o 25%. Brak świeżego odczytu przywraca normalne
  tempo. Nie uruchamia treningu, nie wymusza pomiaru na żywo, nie
  analizuje zdrowia, nie zapisuje pulsu ani nie wysyła danych.
  Przy aktywnym odczycie pulsu nie uruchamiamy wibracji w tej grze.
- Sonar: obracaj koroną wiązkę, by wykryć fikcyjne echo. W watchOS
  wykorzystujemy częstotliwość stuknięć zamiast regulacji ich amplitudy.
  Opcjonalna graficzna podpowiedź. Pięć losowych ech.
- Kieszonkowy stwór: po ręcznym żądaniu odczytu z CMPedometer rośnie za
  kroki z danego dnia. Lokalny zapis doświadczenia i już zaliczonych
  jednostek kroków zapobiega wielokrotnemu naliczeniu. Nie wymaga
  osiągania celu kroków: można rozwijać stwora również w turowych
  pojedynkach, bez udostępniania danych. Nie liczy kroków w tle.
  Urządzenia mają osobne zapisy.

### HealthKit (tylko opcjonalny wariant)

Zwykły workflow używa project.yml i nie dodaje uprawnień HealthKit, aby
nie pogorszyć eksperymentalnej instalacji. Zimne serce działa wtedy
bez realnego pulsu. project-health.yml dodaje HealthKit i flagę
HEALTHKIT_ENABLED do obu targetów, wraz z komunikatem prywatności.
Uruchom na macOS z XcodeGen: bash Scripts/check-health-build.sh
aby sprawdzić kompilację wariantu. Do dystrybucji potrzebne są właściwe
podpisy i profile zawierające uprawnienie HealthKit. Nie zweryfikowano,
czy WatchBridge lub bezpłatne konto obsłużą takie podpisanie; dlatego
nie jest to domyślny IPA. Nawet przy dostępie do danych odczyt może być
opóźniony lub nieobecny. Wariant nie zapisuje danych zdrowotnych.
Dostęp do kroków CoreMotion wymaga zgody i obsługi urządzenia.
Wszystkie powyższe funkcje czujników wymagają fizycznych testów.

Dokumentacja Apple:
- https://developer.apple.com/documentation/healthkit/configuring-healthkit-access
- https://developer.apple.com/documentation/coremotion/cmpedometer
- https://developer.apple.com/documentation/watchkit/wkinterfacedevice/play(_:)

## Nowość 3.5 – Gry na zegarek

Nowa sekcja na początku menu, z czterema dodatkowymi grami i skrótem
do istniejącego Neon Breakout (wariant Arkanoida). Razem 40 różnych gier.

- Sejf: zakręć Digital Crown, a właściwą cyfrę sygnalizuje wibracja.
  Zatwierdź kod przyciskiem, zanim skończy się czas. Pięć losowych kodów,
  kara trzech sekund za błąd; opcjonalna podpowiedź kolorem i strzałki.
- Lądownik: korona reguluje ciąg, grawitacja powoduje opadanie,
  paliwo się zużywa. Pięć misji, miękkie lądowanie wymaga niskiej
  prędkości. Alternatywnie przyciski plus/minus.
- Wieża: dotyk zatrzymuje ruchomy klocek; część, która wystaje, zostaje
  utracona. Idealne dopasowanie daje premię.
- Kod wibracji: odtwarzanie kolorów, cyfr i 1–4 stuknięć na symbol.
  Powtórz sekwencję, która wydłuża się co rundę, do 15 symboli.
- Neon Breakout: szybsza reakcja paletki, zmiana kierunku natychmiast
  przy przeciąganiu palca, precyzyjniejsza korona, poprawiony warunek
  zderzenia piłki z paletką.

Wszystkie gry zapisują wspólne lokalne rekordy i monety. Pauza oraz
przejście aplikacji do tła zatrzymują rundę. Wibracje wykorzystują
WatchKit, na iPhone przewidziano haptics i sterowanie dotykowe.
Nie sprawdzono fizycznych wibracji ani ergonomii na rzeczywistym SE 2.
Testy logiki są dołączone do GitHub Actions, lecz nie uruchomiono ich
lokalnie bez Swift/Xcode.

## Nowość 3.4 – klasyki arcade w Wrist Lab

W katalogu Wrist Lab są teraz dwie kategorie, łącznie 12 efektów.
Sześć nowych, autorskich stylizowanych sylwetek: AK-47, M4A1, MP5,
Desert Eagle, Revolver i Shotgun. Każda ma kolorowe efekty komiksowe
i opcjonalny dźwięk elektroniczny. To ekspozycja arcade bez celowania,
przeciwników, balistyki ani symulacji obsługi prawdziwej broni. Liczba
wirtualnych impulsów jest umowna, nie odpowiada parametrom prawdziwych modeli.
Klasyki obsługiwane są dotykiem, a gesty pozostają w kategorii sci-fi.
Wszystkie pozycje są odblokowane. Dźwięki pozostają domyślnie wyłączone.
Nie testowano jeszcze na urządzeniu.

## Nowość 3.3 – Wrist Lab

Oddzielny tryb swobodny, z głównego menu, niezależny od 36 gier i Pulse Gauntlet.
Zawiera sześć autorskich abstrakcyjnych urządzeń: Photon Prism, Arc Coil,
Gravity Orb, Frost Crystal, Solar Flare i Nova Core. Każde ma własny efekt,
czas regeneracji i pojemność. Wszystkie są od razu dostępne. Nie ma celów,
przeciwników ani nagród walutowych. Licznik impulsów jest sesyjny.

- Wybierz efekt przez menu ustawień lub Digital Crown.
- Dotknij animacji lub przycisku Impuls. Doładuj energię ikoną obrotu.
- Opcjonalne gesty: po włączeniu i powrocie przytrzymaj urządzenie nieruchomo
  przez około pół sekundy. Mały przechył w jedną stronę wyzwala impuls, w drugą
  ładowanie; przed kolejnym gestem wróć do pozycji neutralnej. Nie trzeba machać.
- Natywne wibracje można wyłączyć. Syntetyczne efekty dźwiękowe są domyślnie
  wyłączone. Wyjście audio zależy od systemu i urządzenia; nie potwierdzono
  odtwarzania na głośniku SE 2.
- Czujnik zatrzymuje się po wyjściu, w menu ustawień lub przy utracie aktywności.
- Dodatkowe testy silnika i rozpoznawania przechyłu są w workflow.
  Nie były uruchomione lokalnie (brak Swift/Xcode). Nie zweryfikowano działania
  czujnika, audio i wydajności na fizycznym zegarku.

Tryb jest inspirowany ogólną ideą efektów sci-fi na nadgarstku, bez kopiowania
konkretnych urządzeń, grafiki, dźwięków ani interfejsu Wrist Hero.

## Nowości 3.2 – 12 dodatkowych gier

Na ekranie głównym nadal jest osiem wyróżnionych gier. „Więcej gier (16)”
zachowuje poprzednie gry, a „Nowe gry (12)” otwiera dodatkowy katalog:

| Gra | Zasady |
|---|---|
| Pulse Gauntlet | Fikcyjne impulsy energii, 3 tryby, ruchome cele, 6 fal, ładowanie energii; dotyk, korona lub opcjonalny delikatny przechył |
| Mini Sudoku | Plansza 4×4, losowe cyfry i puste pola |
| Crystal Mines | Saper 6×6, flagi, bezpieczne pierwsze odkrycie |
| Crate Lab | Przepychanie skrzyń przez trzy magazyny |
| Color Lab | Sortowanie kolorów w probówkach |
| Maze Runner | Losowy labirynt 9×9 |
| Neon Breakout | Odbijanie piłki, trzy poziomy klocków |
| Reversi Mini | Plansza 6×6, przeciwnik komputerowy |
| Twin Tiles | Zdejmowanie dostępnych par symboli |
| Spider Mini | Uproszczony pasjans, jeden kolor i sekwencje 7–1 |
| Pocket Billiards | Kule, zderzenia, łuzy, wybór mocy i kierunku |
| Royal Duel | Autorski pojedynek szachopodobny 5×5, zdobycie korony przeciwnika |

To autorskie warianty gatunków obecnych w Wrist Hero i WristJoy, nie kopie
tych aplikacji, ich grafiki ani całej kolekcji. Pulse Gauntlet używa CoreMotion
tylko po włączeniu gestów, kalibruje położenie neutralne i reaguje na delikatny
przechył. Nie wymaga machania ręką. Przy braku czujnika lub przy odmowie
pozostaje sterowanie dotykowe. Czujnik zatrzymuje się po wyjściu, pauzie lub
utracie aktywności. Fizyczne gesty i płynność nie zostały przetestowane na SE 2.
Nowe gry używają tych samych lokalnych monet i rekordów.
Testy logiki są dołączone do workflow, lecz nie uruchomiono ich lokalnie.

## Gry – podstawowy zestaw (24)

Każda pozycja jest autorską, uproszczoną minigrą na mały ekran zegarka.
Nie są to porty, kopie ani oficjalne edycje cudzych gier.

| Rodzaj gry z zamówionej listy | Nazwa w aplikacji | Mechanika |
|---|---|---|
| Budowanie i wydobycie | BlockCraft | Eksploruj generowany świat, wydobywaj, wytwarzaj narzędzia, buduj i przetrwaj noc |
| Miejska jazda | City Rush | Płynna jazda w otwartym mieście; misje, ruch uliczny, pościgi, nitro |
| Drift | Turbo Drift | Omijaj blokady, zbieraj bonusy |
| Piłka nożna | Mini Football | Strzelaj do bramki strzeżonej przez ruchomego bramkarza |
| Przetrwanie zombie | Undead Survival | Walcz z nadciągającymi przeciwnikami, przemieszczaj się |
| Rytmiczne skoki | Neon Pulse | Skacz nad nadjeżdżającymi laserami |
| Latanie między przeszkodami | Wing Hop | Podbijaj lot i przelatuj przez bramy |
| Wąż | Neon Snake | Jedz, rośnij i unikaj zderzeń |
| Obrona przed zombie | Undead Defense | Broń barykady przed falami |
| Strzelanka kosmiczna | Star Blaster | Wystrzeliwuj pociski z poruszającego się okrętu |
| Koszykówka | Street Hoops | Trafiaj w okno czasowe rzutu |
| Wybuchowe łamigłówki | Blast Maze | Oczyszczaj labirynt za pomocą ładunków |
| Bieg z przeszkodami | Metro Sprint | Zmieniaj tory, unikaj pociągów i łap monety |
| Wydobywcza ekonomia | Mining Empire | Kop rudę i inwestuj w większe wydobycie |
| Tower defense | Tower Guard | Buduj wieże, które same eliminują przeciwników |
| Wędkarstwo | Deep Fishing | Łap ryby w odpowiednich kolumnach |
| Ninja | Ninja Leap | Przeskakuj pomiędzy ścianami i omijaj kolce |
| Spadające klocki | Block Stack | Obracaj własne kształty 1–3 pól, wypełniaj rzędy |
| Łączenie liczb | Fusion 512 | Przesuwaj i łącz wartości do 512 |
| Ping Pong | Pocket Ping Pong | Odbijaj piłkę paletką |
| Ucieczka samolotem | Sky Escape | Omijaj chmury burzowe po całej planszy |
| Motocykl | Moto Trial | Skacz motocyklem nad przeszkodami |
| Atak obcych | Alien Swarm | Eliminuj ruchomych obcych, unikaj ich pocisków |
| Dungeon RPG | Dungeon Quest | Eksploruj losowy labirynt, zdobywaj klucz i mikstury, walcz z potworami |

Dotyk działa w grach, Digital Crown w dziewięciu grach (City Rush, Drift, Star Blaster,
Metro Sprint, Deep Fishing, Block Stack, Pocket Ping Pong, Sky Escape,
Alien Swarm). Przed rundą jest krótka instrukcja. Gra pauzuje przy utracie
aktywności, a kliknięcie pauzy umożliwia wznowienie lub zakończenie rundy.
Zdobyte punkty są wymieniane na monety przy zapisie rundy; kolory można
kupić w menu monet.

### City Rush 2.2

Dedykowany silnik i płótno SwiftUI Canvas zastępują dawną planszę z kwadratami.
Miasto 960×960 jednostek, kamera śledząca samochód, ulice, bloki, budynki, parki,
ruch uliczny, pięć misji z paczkami, gwiazdki pościgu, stan pojazdu oraz nitro.
Dotknij odpowiedniej strony mapy lub przeciągnij palec, aby zmienić kierunek.
Digital Crown obraca pojazd. Kwadrat na dole hamuje, przycisk z piorunem dodaje
przyspieszenie. Żółty wskaźnik oznacza odbiór paczki, zielony dostawę; gdy cel
jest poza kadrem, wskaźnik pojawia się na krawędzi. Widok jest z góry (2D), nie jest portem GTA ani światem 3D.
Nie sprawdzono płynności 20 aktualizacji na sekundę na zegarku.

Nowości 2.2:
- Wyjście z auta: przycisk z ikoną pieszego. Auto pozostaje zaparkowane.
- Chodzenie pieszo: dotknij kierunku na mapie lub użyj korony; Stop zatrzymuje.
- Wsiadanie: podejdź do własnego samochodu i naciśnij Auto.
- Budynki: zielone progi oznaczają drzwi. Podejdź do nich pieszo i naciśnij Drzwi.
  Wnętrza zawierają wyposażenie, zapasy i (w części wnętrz) roboty strażnicze.
  Wychodzi się przy zielonym wyjściu na dole wnętrza.
- Celownik strzela fikcyjnymi pociskami w kierunku, w którym postać jest
  skierowana. Na zewnątrz można chwilowo unieruchamiać samochody pościgu,
  a w środku eliminować roboty; zapasy odnawiają amunicję i zdrowie.
- Autorskie animowane intro City Rush (około 6 sekund): przelot kamery
  nad miastem, panorama o zachodzie słońca, ruchome światła i logo.
  Intro jest renderowane lokalnie, odtwarza się tylko przy pierwszym wejściu (lub po ręcznym wybraniu powtórki) i można je pominąć. Nie jest skopiowaną
  animacją, materiałem z GTA VI ani produkcją o jakości AAA.
- Rundy trwają maksymalnie 5 minut.


### BlockCraft 2.3 – survival

Nowy natywny silnik zastępuje wcześniejszą minigrę z planszą 8×8.
- Losowy, odrębny świat 40×40 pól (1600 pól) z jeziorami, brzegami,
  lasami, kamieniami, rudą i krzewami jagód.
- Izometryczna grafika Canvas z oddzielnymi ścianami i wierzchami bloków,
  kamerą podążającą za bohaterem oraz ciemniejszym nocnym terenem.
- Dotknij pola w trybie Idź. Bohater sam wyznaczy trasę po dostępnych polach.
- W trybie Kop podejdź na odległość dwóch pól i dotknij zasobu; narzędzia
  wydobywają go szybciej.
- W plecaku możesz wytworzyć kilof, siekierę, ostrze, deski i lampy.
- Wybierz konstrukcję w plecaku i dotykaj pobliskich pustych pól w trybie Buduj:
  drewniana lub kamienna ściana, podłoga, lampa. Ściany blokują ruch.
- Tryb Broń pozwala atakować pobliskie cienie. Cienie pojawiają się nocą,
  a światło lamp i ściany mogą je zatrzymać.
- Zdrowie i głód są statystykami wyłącznie fikcyjnej postaci. Jagody i
  odpoczynek pomagają bohaterowi. Odrodzenie zachowuje świat i ekwipunek.
- Na Watchu Crown przełącza Auto/Buduj; na iPhone dostępne są również osobne tryby kopania i walki.
- Stan świata jest zapisywany lokalnie co 5 sekund i przy wyjściu.
  Można wrócić do tej samej mapy, ekwipunku i budowli; nowy świat wymaga
  potwierdzenia. iPhone i Watch zapisują osobne światy.

To oryginalny mini-survival z grafiką izometryczną, a nie port Minecrafta.
Nie zawiera pełnych mechanik 3D, nieskończonego świata, wielopiętrowych
budynków ani trybu multiplayer. Nie uruchomiono natywnej kompilacji lub
testu wydajności na fizycznym zegarku.

### Arcade Ultra 3.0 – nowa wersja 22 pozostałych gier

City Rush i BlockCraft mają nadal osobne rozbudowane silniki. Pozostałe
gry zostały podzielone na dwie grupy.

**15 gier akcji z nową animacją Canvas i symulacją 20 aktualizacji/s:**

- Turbo Drift: animowane drogi, auta, bonusy, nitro, poziomy i odcinek 1000 m.
- Mini Football: pięć strzałów, lot piłki, ruchomy bramkarz i cele.
- Undead Survival: płynne poruszanie, fale przeciwników, strzał, amunicja i zapasy.
- Neon Pulse: skok z grawitacją, ruchome przeszkody, kryształy i rosnąca prędkość.
- Wing Hop: grawitacja, podbijanie lotu, przesuwające się bramy i wynik.
- Undead Defense: różne siły przeciwników, obrona barykady i impuls specjalny.
- Star Blaster: płynne latanie, automatyczny strzał, pociski, fale i boss.
- Street Hoops: pięć rzutów, animowany tor piłki i wskaźnik czasu rzutu.
- Metro Sprint: trzy tory, monety, pociągi, krótkie bariery i skok.
- Deep Fishing: animowane ryby, zarzut, branie, szybkie zwijanie i rzadkie ryby.
- Ninja Leap: skoki między ścianami i coraz szybsze kolce.
- Pocket Ping Pong: płynna piłka z odbiciami i rywal sterowany przez komputer.
- Sky Escape: swobodny lot, chmury burzowe, pierścienie i dopalacz.
- Moto Trial: animowany motocykl, skoki z grawitacją, trasa i przeszkody.
- Alien Swarm: ruchome formacje, ostrzał przeciwników i kolejne fale.

**7 gier taktycznych z nową grafiką Canvas i dodatkowymi regułami:**

- Neon Snake: widoczny wąż z ciągłym ciałem, owoce, przeszkody i wzrost tempa.
- Blast Maze: własne plansze z przeszkodami, animacja wybuchu, trzy etapy.
- Mining Empire: kilofy, robotnicy, automatyczne wydobycie i sprzedaż rudy.
- Tower Guard: kręta ścieżka, fale, zasięg, pancerz i trzy poziomy wież.
- Block Stack: różne oryginalne figury, kolorowe bloki, podgląd lądowania,
  obrót przy krawędzi i rosnące tempo.
- Fusion 512: wykonanie z kolorowymi płytkami, cel 512 i sterowanie gestami.
- Dungeon Quest: trzy losowe piętra, potwory, doświadczenie, mikstury, klucze.

Gry akcji mają animowane postacie i przedmioty rysowane proceduralnie,
ale są nadal prostymi, autorskimi minigrami, a nie pełnowymiarowymi
komercyjnymi tytułami 3D. Wydajność renderowania i wygląd na SE 2
wymagają sprawdzenia. Rozgrywka ma działać offline, a zapisy punktów i monet
pozostają lokalne. Testy źródłowe są częścią workflow; nie zostały
uruchomione w środowisku bez kompilatora Swift.

### Arcade Ultra 3.1 – ergonomia SE 2 (40 mm)

Na głównym ekranie znajduje się osiem gier: Neon Snake, Wing Hop, Neon Pulse,
Fusion 512, Pocket Ping Pong, Turbo Drift, City Rush i BlockCraft.
Pozostałe 16 jest zachowane w osobnej sekcji „Więcej gier”, podzielonej
na kategorie. Rekordy nie są kasowane. Karty mają większe czcionki i
nie tworzą już nowych silników w celu animowania miniatur.

**City Rush:** mapa wykorzystuje całą dostępną powierzchnię, nakładki HUD
zamiast osobnych rzędów, trzy kontekstowe przyciski o wysokości 44 pt.
Teksty rozgrywki 12–13 pt, większy przycisk pauzy. Gdy w pobliżu są
jednocześnie samochód i drzwi, dostępny jest wybór akcji. Przycisk gry
zachowuje pamięć obejrzenia/pominięcia intro, a ręczna powtórka jest
na ekranie startowym.

**Oszczędny obraz:** domyślnie na Watch symulacja City Rush nadal wykonuje
20 kroków na sekundę, ale widok otrzymuje jedną zmianę stanu na dwa kroki
(cel 10 odświeżeń gry na sekundę zamiast 20). Na iPhonie pozostaje 20.
Można przełączyć ustawienie na ekranie startowym lub pauzie. Gdy gra jest
w pauzie, nieaktywna, po zakończeniu lub gdy wyświetlono dialog akcji,
zadanie zegara jest anulowane. Obiekty pojazdów spoza kadru nie są
renderowane. Wartości są założeniami harmonogramu, nie pomiarami FPS
ani oszczędności baterii.

**BlockCraft:** większe bloki w zbliżeniu na Watch, świat 40×40 bez zmian,
mapa pod nakładkami, dwa główne tryby Auto/Buduj. Auto rozpoznaje zasoby
i przeciwników: podchodzi do zasięgu pojedynczym wyszukiwaniem drogi,
wydobywa automatycznie i śledzi wybranego przeciwnika w walce.
Plecak ma dwie zakładki Craft/Buduj, większe wiersze z kosztem i
osobną akcję usuwania własnych bloków. Zapisy świata zostają pod tym
samym kluczem. W pozostałych grach zwiększono czytelność HUD.

#### Test na fizycznym Apple Watch SE 2

1. Po zbudowaniu IPA sprawdź każdy z 8 skrótów i sekcję pozostałych 16.
2. W City Rush wyjdź z gry i wejdź ponownie: intro nie powinno wracać
   po ukończeniu lub pominięciu. Sprawdź ręczną powtórkę.
3. W trybie jazdy oraz pieszym upewnij się, że HUD nie zasłania środka
   mapy i że wszystkie trzy przyciski można nacisnąć bez przypadkowego
   działania. Sprawdź wejścia do budynków i cel poza kadrem.
4. Porównaj dziesięciominutowe rundy przy tej samej jasności ekranu,
   podobnej trasie, ustawieniach połączeń i temperaturze. Zanotuj
   spadek procentowy baterii oraz przycięcia w trybie oszczędnym i
   płynnym. Powtórz kilka razy – pojedynczy odczyt procentowy jest
   zbyt niedokładny do stwierdzenia różnicy.
5. W BlockCraft dotknij odległego drzewa; samoczynne podejście i
   wydobycie powinny zakończyć się dodaniem surowca. Sprawdź przełącznik
   Buduj, ładowanie zapisu, dobór konstrukcji i anulowanie akcji.
6. Sprawdź pauzę, przejście ekranu w uśpienie i wznowienie. Gra
   nie powinna wykonywać symulacji w tle.

Kompilacja, renderowanie na urządzeniu, pomiary baterii i test fizyczny
nie zostały wykonane w środowisku przygotowania projektu. Przed
instalacją uruchom workflow; zawiera test porównania grupowania
kroków symulacji oraz automatycznego podejścia w BlockCraft.

## 1. GitHub na Windowsie – budowanie bez Maca

### Najłatwiej przez przeglądarkę GitHub na komputerze

1. Rozpakuj ZIP. Otwórz folder WatchArcadeUltra. W środku są Shared, Phone,
   Watch, project.yml, Scripts, Tests oraz ukryty folder .github.
2. Wejdź na https://github.com/new i stwórz własne repozytorium o nazwie
   WatchArcadeUltra. Możesz wybrać Private, ale darmowe minuty macOS są
   ograniczone; sprawdź swój limit. Publiczne repo udostępnia kod każdemu.
3. Najpewniejszy sposób przesłania całego folderu to Git for Windows
   (https://git-scm.com/download/win). Otwórz Git Bash w rozpakowanym
   folderze, w którym znajduje się project.yml, i wykonaj:

   ```bash
   git init
   git add .
   git commit -m "Watch Arcade Ultra v2"
   git branch -M main
   git remote add origin https://github.com/TWOJ_LOGIN/WatchArcadeUltra.git
   git push -u origin main
   ```

   Zamień TWOJ_LOGIN na swój nick. Repo powinno być puste. Jeśli Git
   wymaga nazwy i maila do commita, ustaw git config user.name oraz
   git config user.email na własne dane. Logowanie przez Git Credential Manager.
   Nie wrzucaj haseł, certyfikatów ani plików parowania do repo.

4. W repozytorium wejdź w Actions → Build Watch Arcade Ultra IPA.
   Jeżeli trzeba, wybierz Run workflow → main → Run workflow.
   Wysłanie kodu na main również uruchamia kompilację automatycznie.
5. Po zielonym wyniku wejdź w przebieg i pobierz artefakt
   WatchArcadeUltra-IPA (w sekcji Artifacts).
6. Rozpakuj pobrany artefakt. W nim jest WatchArcadeUltra.ipa oraz suma SHA-256.
   W razie czerwonego wyniku otwórz krok Test engine and build IPA i zachowaj
   pierwsze komunikaty error: – bez zielonego wyniku nie ma gotowego IPA.

Alternatywnie GitHub Desktop może opublikować folder zawierający cały projekt;
nie pomijaj .github/workflows/build.yml. Gdy wysyłasz przez stronę,
sprawdź, czy workflow jest widoczny w repo na właściwej ścieżce.

### Jak działa budowanie

GitHub Actions korzysta z macOS 15, Xcode (16.4 jeśli dostępny) i XcodeGen.
Skrypt buduje dwa natywne cele osobno (iPhone arm64 oraz Watch arm64_32
dla SE 2), następnie tworzy archiwum:

```
Payload/
  WatchArcadeUltra.app/
    Info.plist
    WatchArcadeUltra
    Watch/
      ArcadeWatch.app/
        Info.plist
        ArcadeWatch
```

Obie aplikacje mają zgodne identyfikatory (watch jest potomkiem ID iPhone'a).
Skrypt sprawdza skład archiwum, platformy i binaria Mach-O. Podpis ad-hoc
jest techniczny, nie uprawnia do instalacji; narzędzie podpisujące musi
nadać prawidłowe profile dla urządzeń i ponownie podpisać oba cele.

Zdecydowano się na katalog Watch/, ponieważ taki układ dokumentuje
WatchBridge. Nowsze Xcode mogą osadzać aplikację w PlugIns/; dlatego ten
projekt nie polega na automatycznej fazie osadzania XcodeGen.
To eksperymentalna zgodność formatu, a nie potwierdzona instalacja.

Minimalne cele: iOS 16, watchOS 9.2. Są to wartości w projekcie, a nie
gwarancja zgodności z każdą przyszłą wersją oprogramowania.

## 2. Windows – eksperymentalna instalacja WatchBridge

Stan dokumentacji sprawdzony 21.12.2026. Projekt przeniesiono do
https://github.com/AdminZachary/WatchBridge . Korzystaj z jego aktualnego README
i Releases: https://github.com/AdminZachary/WatchBridge/releases .
Starsze repozytorium iloader-for-windows jest historyczne.

**Wymagania opisane przez autorów:** Windows 10 22H2 lub Windows 11 x64,
Apple Mobile Device Service z Apple Devices lub iTunes, aktualny WebView2,
iPhone już sparowany z zegarkiem, kabel USB z transmisją danych, konto Apple
i tryb deweloperski. Narzędzie nie jest produktem Apple. Nie wysyłaj nikomu
hasła, kodu 2FA, danych parowania, certyfikatów ani prywatnych kluczy.
Program może korzystać z usług uwierzytelniania; zapoznaj się z jego
kodem, dokumentacją i ryzykiem przed zalogowaniem. Jeżeli nie ufasz
oprogramowaniu lub Windows je blokuje, nie uruchamiaj go.

1. Zainstaluj Apple Devices z Microsoft Store albo iTunes zgodnie z README
   WatchBridge, upewnij się, że komputer widzi iPhone'a po USB.
2. Z Releases pobierz aktualny pakiet Windows. Stare wydania używały nazwy
   watchbridge-windows.zip. Jeśli jest plik sum kontrolnych, porównaj SHA-256
   w PowerShell: Get-FileHash .\WatchBridge.exe -Algorithm SHA256.
   Samo zgodne SHA nie gwarantuje bezpieczeństwa niepodpisanego programu.
3. Podłącz odblokowanego iPhone'a z już sparowanym Apple Watchem.
   W WatchBridge wybierz iPhone'a i funkcję przygotowania zegarka do
   trybu deweloperskiego. Potwierdź własnoręcznie zaufanie tam, gdzie jest wymagane.
4. Na zegarku w Ustawienia → Prywatność i bezpieczeństwo → Tryb deweloperski
   włącz opcję, uruchom go ponownie i potwierdź. Na iPhonie też może być potrzebny
   tryb deweloperski. Zmniejsza on część zabezpieczeń urządzenia. Jeśli urządzenie
   jest zarządzane / nie masz prawa włączać trybu albo przełącznik się nie pojawia,
   zatrzymaj się.
5. W programie sprawdź ponownie stan zegarka. Wybierz funkcję instalowania
   companion IPA; zgodnie z instrukcją programu zaloguj się lokalnie na konto Apple
   i wybierz WatchArcadeUltra.ipa, NIE ZIP źródłowy.
6. Program powinien podpisać obie aplikacje i spróbować zainstalować je na iPhonie
   oraz zegarku. Otwórz ikonę Arcade Ultra na zegarku i sprawdź, czy działa.
7. Autorzy dokumentują odnawianie podpisu przed upływem 7 dni. Bez odnowienia
   aplikacja podpisana darmowym kontem może przestać się uruchamiać. Nie
   potwierdzono odnawiania na Twojej konfiguracji. Nie usuwaj aplikacji bez
   potrzeby, jeśli zależy Ci na rekordach: lokalny zapis może zostać skasowany.

Jeżeli podpisanie lub instalacja nie zadziała, nie ma gwarantowanego
darmowego obejścia. Zapisz błąd (bez danych osobowych) i aktualne faktyczne
wersje systemów; nie wyłączaj Windows Defender ani innych zabezpieczeń.
Konfiguracje fizyczne wymienione w starszym README: iPhone 17 Pro + Ultra 2
oraz iPhone 13 Pro + Series 7. To nie jest test SE 2 ani naszej aplikacji.
W szczególności nie wiadomo, czy WatchBridge zaakceptuje bieżącą wersję systemu,
podpis ad-hoc i pojedynczy cel watchOS spakowany w katalogu Watch/.

## 3. Testy i ograniczenia

- Tests/Smoke.swift testuje liczbę gier, losowe wejścia, rozmiary plansz oraz
  przykładowe reguły Fuzji, budowania, dostaw, wież i ładunków. Jest uruchamiany
  przed budową w workflow; nie został uruchomiony tutaj (brak Swift/Xcode).
- Interfejs jest zaprojektowany pod małą powierzchnię, ale nie był renderowany na
  prawdziwym zegarku; wielkość przycisków i komfort sterowania trzeba ocenić na SE 2.
- Użyj zwykłej pauzy i graj w czasie wolnym. Nie ma funkcji maskowania aplikacji.
- Brak sieci w samej grze; do pobrania kodu, kompilacji, autoryzacji i odnawiania
  podpisu może być potrzebny internet.
- Motywy zmieniają główny kolor gry, nie są oddzielnymi modelami postaci.

## Źródła techniczne

- WatchBridge: https://github.com/AdminZachary/WatchBridge
- Starsza dokumentacja Windows: https://github.com/lukaschan/iloader-for-windows/blob/main/README.en.md
- Przeniesienie repo: https://github.com/AdminZachary/iloader-for-windows
- Dokumentacja Apple: https://developer.apple.com/documentation/watchos-apps/migrating-to-a-single-target-watchos-app
- Powiązanie z iPhone: https://developer.apple.com/documentation/bundleresources/information-property-list/wkcompanionappbundleidentifier
- Tryb deweloperski: https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device
- Informacja o zmianie katalogu osadzania: https://github.com/yonaskolb/XcodeGen/issues/1613
- GitHub runner images: https://github.com/actions/runner-images
