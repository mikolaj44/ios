# FoodGuard — funkcje i sprawdzenie w Xcode

Implementacja używa standardowych kontrolek SwiftUI zgodnych z iOS 15.2.
Zakładki: Start, Produkty, Statystyki, Więcej. Skaner i ręczne dodawanie są
dostępne przez przycisk aparatu (w skanerze jest opcja dodania ręcznego).
Więcej otwiera menu „Jak używać?” i „Informacje”. Kategorie, powiadomienia
i bezpośrednie dodawanie są dostępne także w menu ustawień w Statystykach.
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
4. Sprawdź wyszukiwanie, filtr kategorii, sortowanie datą i nazwą oraz Historia.
5. Dotknij karty produktu i sprawdź animowane wysunięcie trzech akcji.
   Zużyj/Wyrzuć dla ilości większej niż 1 pozwala wybrać ilość.
   Cofnij operację i sprawdź sumę ilości w historii i statystykach.
   Edytuj otwiera formularz bez ekranu informacji o produkcie.
6. W historii przywróć produkt; sprawdź listę aktywną i zmianę statystyk.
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

## Dane i ograniczenia

- Stare produkty bez statusu są odczytywane jako aktywne, bez zmiany UUID.
- Nieudany odczyt pliku blokuje jego nadpisanie; interfejs zgłasza błąd.
- Historia zachowuje datę operacji i ilość, wykres obejmuje ostatnie 28 dni.
- Statystyki dotyczą sztuk, nie kilogramów ani oszczędności finansowych.
- EAN identyfikuje rodzaj produktu, nie datę partii; datę podaje użytkownik.
  Opcjonalny szacunek pochodzi wyłącznie z okresu ustawionego przez użytkownika
  dla kategorii (przycisk suwaków na liście kategorii). Zastosowanie jest jawne.
- Open Food Facts: https://world.openfoodfacts.org, dane na licencji ODbL.
- Maksymalnie 60 najbliższych przypomnień; plan odświeża się po zmianach
  produktów i po powrocie do aplikacji. Dla dużej spiżarni trzeba okresowo
  otwierać aplikację, aby zaplanować dalsze terminy.

W środowisku Windows nie ma Swift/Xcode ani symulatora iOS. Kompilacja,
testy XCTest, aparat i dostarczenie powiadomień wymagają sprawdzenia na Macu.
