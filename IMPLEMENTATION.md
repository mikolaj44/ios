# FoodGuard — funkcje i sprawdzenie w Xcode

Implementacja używa standardowych kontrolek SwiftUI zgodnych z iOS 15.2.
Zakładki: Start, Produkty, Statystyki, Więcej. Skaner i ręczne dodawanie są
dostępne przez przycisk aparatu (w skanerze jest opcja dodania ręcznego).
Więcej otwiera menu „Jak używać?” i „Informacje”. Kategorie, powiadomienia
i bezpośrednie dodawanie są dostępne także po przytrzymaniu nagłówka Statystyki.
Dzwonek na ekranie Start otwiera aktywne produkty posortowane terminem,
bez filtrów. Karty po dotknięciu odsuwają się, odsłaniając Zużyj/Edytuj/Wyrzuć.
„Jak używać?” odtwarza przykładowy strumień Apple w natywnym odtwarzaczu;
docelowy film instruktażowy można podmienić w TutorialView.

## Scenariusze odbioru na Macu / iPhonie

1. Uruchom testy FoodGuardTests (Cmd+U): granica północy, odczyt starego JSON,
   zachowanie historii podczas kodowania i dekodowania.
2. Dodaj ręcznie produkt, wybierz datę i kategorię, zapisz. Zamknij i uruchom
   aplikację ponownie — produkt i ilość muszą pozostać.
3. W formularzu wybierz Kategoria, dodaj własną. Sprawdź odrzucenie pustej
   nazwy oraz duplikatu z inną wielkością liter. Wróć i zapisz produkt.
4. W Moje produkty dotknij lupy; wpisz nazwę, wyczyść i zamknij pole.
   Wyszukiwanie ma działać zarówno dla aktywnych produktów, jak i historii.
   Sprawdź filtr kategorii oraz sortowanie datą i nazwą.
5. Dotknij karty produktu i sprawdź animowane wysunięcie trzech akcji.
   Zużyj/Wyrzuć zawsze pokazuje systemowe potwierdzenie „Czy jesteś pewien?”.
   Anulowanie nie zmienia danych. Ilość większa niż 1 pozwala wybrać ilość
   i potwierdzić ją przed zapisem.
   Cofnij operację i sprawdź sumę ilości w historii i statystykach.
   Edytuj otwiera formularz bez ekranu informacji o produkcie.
6. Historia jest tylko do podglądu: bez rozwijania, edycji, cofania i przywracania.
   Sprawdź zielone Zużyto i żółte Wyrzucono z godziną i datą operacji.
7. Otwórz skaner na fizycznym urządzeniu. Sprawdź zgodę i odmowę dostępu do
   kamery, znany EAN, nieznany EAN, błędny kod oraz brak sieci. Każdy przypadek
   pozwala dodać produkt ręcznie. Dane z Open Food Facts należy zweryfikować.
8. Włącz przypomnienia, sprawdź uprawnienia w Ustawieniach iOS. Produkt z datą
   w przyszłości otrzymuje przypomnienie dzień wcześniej i w dniu terminu
   o 9:00. Zużycie/wyrzucenie usuwa przypomnienia. Wyłączenie opcji usuwa plan.
9. Sprawdź mały iPhone, iPada, obrót, tryb ciemny oraz duży rozmiar tekstu.
10. Wybierz kategorię o bardzo długiej nazwie. Przyciski Sortuj i Kategoria
    muszą zachować szerokość, nazwę skrócić wielokropkiem, a chevron pozostawić
    widoczny. Dzwonek ma wyczyścić kategorię, wyszukiwanie i wybrany sort.
11. Formularz dodawania i edycji ma kartę produktu, grupowane pola i przycisk
    zapisu. Przejście do kategorii i powrót nie mogą zgubić zmian formularza.
    Plus kategorii otwiera panel z X, polem Nazwa i niebieskim zatwierdzeniem.
    Pod nazwą ustaw przewidywany okres ważności w dniach. Zapisana kategoria
    ma zachować ten okres po ponownym uruchomieniu. Na iOS 16+ panel ma
    wysokość 320 pkt; na iOS 15 używa prezentacji systemowej.
12. Zmień kategorię w dodawaniu i edycji: termin ma zostać ustawiony na dzisiaj
    plus okres kategorii. Kategoria bez ustawionego okresu zachowuje datę.
    Ręczna korekta daty po wyborze kategorii musi zostać zachowana po zapisie.
    Okres istniejącej kategorii można zmienić w menu po jej przytrzymaniu.
13. Zeskanuj produkt z obrazem w Open Food Facts: zdjęcie musi pojawić się
    w formularzu, na liście i w historii. Przy braku obrazu lub awarii sieci
    widoczna jest ikona zastępcza. Adres zdjęcia jest zapisywany z produktem.
14. Statystyki: przełącz 4/8/12 tygodni; sprawdź pierścień, legendę, słupki
    i zerowy stan bez produktów. Ilości w słupkach muszą sumować się do zużytych
    i wyrzuconych w wybranym okresie. Bieżący tydzień jest ostatnim słupkiem.

## Dane i ograniczenia

- Stare produkty bez statusu są odczytywane jako aktywne, bez zmiany UUID.
- Nieudany odczyt pliku blokuje jego nadpisanie; interfejs zgłasza błąd.
- Historia zachowuje datę operacji i ilość. Statystyki obejmują wybrane 4/8/12
  tygodni kalendarzowych, z bieżącym tygodniem włącznie. Pierścień obejmuje
  zużyte/wyrzucone w tym okresie oraz wszystkie obecnie aktywne produkty.
- Statystyki dotyczą sztuk, nie kilogramów ani oszczędności finansowych.
- EAN identyfikuje rodzaj produktu, nie datę partii; datę podaje użytkownik.
  Opcjonalny szacunek pochodzi wyłącznie z okresu ustawionego przez użytkownika
  dla kategorii. Zmiana kategorii automatycznie nadpisuje datę: dzisiaj + okres.
  Bez ustawionego okresu termin pozostaje bez zmian; użytkownik może go poprawić.
- Open Food Facts: https://world.openfoodfacts.org, dane na licencji ODbL.
- Maksymalnie 60 najbliższych przypomnień; plan odświeża się po zmianach
  produktów i po powrocie do aplikacji. Dla dużej spiżarni trzeba okresowo
  otwierać aplikację, aby zaplanować dalsze terminy.

W środowisku Windows nie ma Swift/Xcode ani symulatora iOS. Kompilacja,
testy XCTest, aparat i dostarczenie powiadomień wymagają sprawdzenia na Macu.
