from __future__ import annotations

from dataclasses import dataclass
from typing import List

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill, Border, Side
from openpyxl.utils import get_column_letter


@dataclass(frozen=True)
class Step:
    num: int
    action: str
    expected: str


@dataclass(frozen=True)
class TestCase:
    tc_id: str
    title: str
    summary: str
    preconditions: str
    steps: List[Step]


HEADER_FILL = PatternFill("solid", fgColor="1F4E79")
SECTION_FILL = PatternFill("solid", fgColor="D9E1F2")
THIN = Side(style="thin", color="000000")
BORDER = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)


def _set_col_width(ws, col: int, width: float) -> None:
    ws.column_dimensions[get_column_letter(col)].width = width


def _cell(ws, r: int, c: int, value: str | None = None, *, bold: bool = False, fill=None, wrap: bool = True):
    cell = ws.cell(row=r, column=c, value=value)
    cell.font = Font(bold=bold)
    cell.alignment = Alignment(vertical="top", wrap_text=wrap)
    if fill is not None:
        cell.fill = fill
    return cell


def _apply_border(ws, r1: int, c1: int, r2: int, c2: int) -> None:
    for r in range(r1, r2 + 1):
        for c in range(c1, c2 + 1):
            ws.cell(row=r, column=c).border = BORDER


def render_test_case(ws, tc: TestCase) -> None:
    ws.title = tc.tc_id

    # Columns: A (#), B (Step actions), C (Expected Results)
    _set_col_width(ws, 1, 6)
    _set_col_width(ws, 2, 65)
    _set_col_width(ws, 3, 65)

    # Top header
    ws.merge_cells(start_row=1, start_column=1, end_row=1, end_column=3)
    h = _cell(ws, 1, 1, "Test Case", bold=True, fill=HEADER_FILL)
    h.font = Font(bold=True, color="FFFFFF", size=14)
    h.alignment = Alignment(horizontal="left", vertical="center")
    ws.row_dimensions[1].height = 22

    # Section labels (English) + Ukrainian content
    _cell(ws, 3, 1, "Test Case Title", bold=True, fill=SECTION_FILL)
    ws.merge_cells(start_row=3, start_column=2, end_row=3, end_column=3)
    _cell(ws, 3, 2, tc.title)

    _cell(ws, 5, 1, "Summary", bold=True, fill=SECTION_FILL)
    ws.merge_cells(start_row=5, start_column=2, end_row=5, end_column=3)
    _cell(ws, 5, 2, tc.summary)

    _cell(ws, 7, 1, "Preconditions", bold=True, fill=SECTION_FILL)
    ws.merge_cells(start_row=7, start_column=2, end_row=7, end_column=3)
    _cell(ws, 7, 2, tc.preconditions)

    # Steps table header
    start = 9
    _cell(ws, start, 1, "#", bold=True, fill=SECTION_FILL, wrap=False)
    _cell(ws, start, 2, "Step actions", bold=True, fill=SECTION_FILL)
    _cell(ws, start, 3, "Expected Results", bold=True, fill=SECTION_FILL)

    # Steps
    r = start + 1
    for step in tc.steps:
        _cell(ws, r, 1, str(step.num), wrap=False)
        _cell(ws, r, 2, step.action)
        _cell(ws, r, 3, step.expected)
        ws.row_dimensions[r].height = 60
        r += 1

    # Add a few empty rows to match the template feel
    for _ in range(3):
        _cell(ws, r, 1, "")
        _cell(ws, r, 2, "")
        _cell(ws, r, 3, "")
        ws.row_dimensions[r].height = 60
        r += 1

    # Borders around key blocks
    _apply_border(ws, 3, 1, 3, 3)
    _apply_border(ws, 5, 1, 5, 3)
    _apply_border(ws, 7, 1, 7, 3)
    _apply_border(ws, start, 1, r - 1, 3)


def main() -> None:
    test_cases: List[TestCase] = [
        TestCase(
            tc_id="TC-001",
            title="Логін користувача з валідними даними",
            summary="Перевірити успішний вхід користувача та перехід на головний екран бронювання.",
            preconditions="Існує користувач у FirebaseAuth; у Firestore є users/{uid} з role=user.",
            steps=[
                Step(1, "Відкрити додаток.", "Відкривається екран входу (LoginScreen)."),
                Step(2, "Ввести валідний Email та пароль; натиснути «Увійти».", "Успішна авторизація; відкривається GymBookingHome."),
            ],
        ),
        TestCase(
            tc_id="TC-002",
            title="Логін адміністратора з валідними даними",
            summary="Перевірити, що адмін після входу бачить адмінський список залів.",
            preconditions="Існує користувач у FirebaseAuth; у Firestore є users/{uid} з role=admin.",
            steps=[
                Step(1, "Відкрити додаток.", "Відкривається LoginScreen."),
                Step(2, "Ввести валідний Email та пароль; натиснути «Увійти».", "Відкривається AdminGymListScreen (Усі зали)."),
            ],
        ),
        TestCase(
            tc_id="TC-003",
            title="Логін з некоректним форматом email",
            summary="Перевірити валідацію email на екрані входу.",
            preconditions="Додаток встановлено; користувач знаходиться на LoginScreen.",
            steps=[
                Step(1, "У полі Email ввести значення некоректного формату (наприклад, testgmail.com).", "Показано SnackBar «Некоректна електронна адреса.»"),
                Step(2, "Натиснути «Увійти».", "Вхід не виконується; користувач лишається на LoginScreen."),
            ],
        ),
        TestCase(
            tc_id="TC-004",
            title="Логін з порожнім паролем",
            summary="Перевірити, що порожній пароль не приймається.",
            preconditions="Користувач на LoginScreen.",
            steps=[
                Step(1, "Ввести валідний Email, залишити поле Пароль порожнім.", "Дані введені."),
                Step(2, "Натиснути «Увійти».", "Показано SnackBar «Пароль не може бути порожнім.»; вхід не виконується."),
            ],
        ),
        TestCase(
            tc_id="TC-005",
            title="Логін з неправильним паролем",
            summary="Перевірити повідомлення про помилку wrong-password.",
            preconditions="У FirebaseAuth існує користувач з вказаним email.",
            steps=[
                Step(1, "Ввести існуючий Email та неправильний пароль; натиснути «Увійти».", "Показано SnackBar «Пароль неправильний.»"),
            ],
        ),
        TestCase(
            tc_id="TC-006",
            title="Логін з неіснуючим користувачем",
            summary="Перевірити повідомлення user-not-found.",
            preconditions="Користувач на LoginScreen.",
            steps=[
                Step(1, "Ввести Email, якого немає у FirebaseAuth, та будь-який пароль; натиснути «Увійти».", "Показано SnackBar «Користувача з таким email не знайдено.»"),
            ],
        ),
        TestCase(
            tc_id="TC-007",
            title="Реєстрація нового користувача (успішно)",
            summary="Перевірити успішну реєстрацію та створення документа users.",
            preconditions="Користувач не залогінений; email ще не зареєстрований.",
            steps=[
                Step(1, "Відкрити екран реєстрації.", "Відкрився RegisterScreen."),
                Step(2, "Заповнити ім’я/прізвище, валідний Email, пароль >= 8; натиснути «Зареєструватися».", "Користувач створений у FirebaseAuth; у Firestore створений users/{uid} з role=user; перехід на LoginScreen."),
            ],
        ),
        TestCase(
            tc_id="TC-008",
            title="Реєстрація з коротким паролем",
            summary="Перевірити валідацію мінімальної довжини пароля.",
            preconditions="Користувач на RegisterScreen.",
            steps=[
                Step(1, "Ввести валідний Email і пароль довжиною < 8; натиснути «Зареєструватися».", "Показано SnackBar «Пароль має містити щонайменше 8 символів.»; реєстрація не виконується."),
            ],
        ),
        TestCase(
            tc_id="TC-009",
            title="Реєстрація без імені або прізвища",
            summary="Перевірити, що обов’язкові поля ПІБ валідні.",
            preconditions="Користувач на RegisterScreen.",
            steps=[
                Step(1, "Ввести Email та пароль >= 8, але залишити ім’я або прізвище порожнім; натиснути «Зареєструватися».", "Показано SnackBar з проханням ввести ім'я та прізвище; реєстрація не виконується."),
            ],
        ),
        TestCase(
            tc_id="TC-010",
            title="AuthWrapper: відсутній users/{uid} після входу",
            summary="Перевірити, що при відсутності документа користувач буде розлогінений.",
            preconditions="Користувач залогінений у FirebaseAuth, але у Firestore немає users/{uid}.",
            steps=[
                Step(1, "Перезапустити додаток.", "Після перевірки документа виконується signOut і відкривається LoginScreen."),
            ],
        ),
        TestCase(
            tc_id="TC-011",
            title="Logout з екрана користувача",
            summary="Перевірити вихід з акаунта користувача.",
            preconditions="Користувач залогінений і знаходиться на GymBookingHome.",
            steps=[
                Step(1, "Натиснути іконку виходу у AppBar.", "Виконується вихід і відкривається LoginScreen."),
            ],
        ),
        TestCase(
            tc_id="TC-012",
            title="Logout з екрана адміністратора",
            summary="Перевірити вихід з акаунта адміністратора.",
            preconditions="Адмін залогінений і знаходиться на AdminGymListScreen.",
            steps=[
                Step(1, "Натиснути іконку logout у AppBar.", "Виконується вихід і відкривається LoginScreen."),
            ],
        ),
        TestCase(
            tc_id="TC-013",
            title="Список залів: порожня колекція gyms",
            summary="Перевірити повідомлення для порожнього списку залів.",
            preconditions="Користувач залогінений як user; у Firestore колекція gyms пуста.",
            steps=[
                Step(1, "Відкрити GymBookingHome.", "Показано текст «Немає доступних залів»."),
            ],
        ),
        TestCase(
            tc_id="TC-014",
            title="Список залів: зал без зображень",
            summary="Перевірити відображення картки залу без imageUrls.",
            preconditions="У Firestore є зал з imageUrls=[].",
            steps=[
                Step(1, "Відкрити GymBookingHome.", "Картка залу відображається з плейсхолдером замість фото; без падіння."),
            ],
        ),
        TestCase(
            tc_id="TC-015",
            title="Перехід на деталі залу",
            summary="Перевірити відкриття екрану деталей залу.",
            preconditions="Користувач на GymBookingHome; є принаймні 1 зал.",
            steps=[
                Step(1, "Натиснути «Деталі» на будь-якій картці залу.", "Відкривається GymDetailsScreen з коректними даними."),
            ],
        ),
        TestCase(
            tc_id="TC-016",
            title="Деталі залу: порожня галерея фото",
            summary="Перевірити поведінку галереї при відсутніх фото.",
            preconditions="Зал має imageUrls=[].",
            steps=[
                Step(1, "Відкрити GymDetailsScreen для залу без фото.", "Екран не падає; UI відображається коректно (зафіксувати UX, якщо є порожній блок)."),
            ],
        ),
        TestCase(
            tc_id="TC-017",
            title="Перехід на екран бронювання",
            summary="Перевірити навігацію з деталей залу на BookingScreen.",
            preconditions="Користувач на GymDetailsScreen.",
            steps=[
                Step(1, "Натиснути кнопку «Забронювати».", "Відкривається BookingScreen для обраного залу."),
            ],
        ),
        TestCase(
            tc_id="TC-018",
            title="Бронювання: валідація порожніх Email/Phone",
            summary="Перевірити, що без контактних даних бронювання не створюється.",
            preconditions="Користувач на BookingScreen.",
            steps=[
                Step(1, "Не вводити телефон та email; натиснути «Підтвердити бронювання».", "Показано SnackBar про необхідну інформацію; запис у Firestore не створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-019",
            title="Бронювання: невалідний email",
            summary="Перевірити валідацію формату email на BookingScreen.",
            preconditions="Користувач на BookingScreen.",
            steps=[
                Step(1, "Ввести валідний телефон та невалідний email (наприклад, user@); натиснути підтвердження.", "Показано SnackBar «Невірний формат email!»; запис не створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-020",
            title="Бронювання: невалідний телефон",
            summary="Перевірити валідацію номера телефону.",
            preconditions="Користувач на BookingScreen.",
            steps=[
                Step(1, "Ввести валідний email та невалідний телефон (наприклад, 123); натиснути підтвердження.", "Показано SnackBar «Невірний номер телефону!»; запис не створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-021",
            title="Бронювання: вибір часу у минулому (сьогодні)",
            summary="Перевірити, що не можна вибрати час у минулому для поточної дати.",
            preconditions="Користувач на BookingScreen; обрана дата = сьогодні.",
            steps=[
                Step(1, "Відкрити вибір часу та обрати час, який менший за поточний.", "Показано SnackBar про заборону минулого часу; час не встановлюється."),
            ],
        ),
        TestCase(
            tc_id="TC-022",
            title="Бронювання: успішне створення (вільний слот)",
            summary="Перевірити happy-path бронювання на 2 години.",
            preconditions="У Firestore немає конфліктних бронювань для цього залу в обраний час.",
            steps=[
                Step(1, "Вибрати майбутні дату/час; ввести валідні телефон та email; натиснути підтвердження.", "Створюється запис у bookings; показано діалог підтвердження."),
            ],
        ),
        TestCase(
            tc_id="TC-023",
            title="Бронювання: конфлікт часу (той самий старт)",
            summary="Перевірити, що повторне бронювання того ж слоту заборонене.",
            preconditions="У Firestore є бронювання для цього залу на обрані дату/час.",
            steps=[
                Step(1, "Спробувати забронювати той самий час; натиснути підтвердження.", "Показано повідомлення про зайнятий час; запис не створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-024",
            title="Бронювання: конфлікт часу (перекриття в середині 2 год)",
            summary="Перевірити заборону перекриття інтервалів бронювання.",
            preconditions="Є бронювання 10:00–12:00 (за правилом 2 години).",
            steps=[
                Step(1, "Спробувати забронювати час 11:00; натиснути підтвердження.", "Відображається конфлікт; бронювання не створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-025",
            title="Бронювання: дозволений слот на межі завершення",
            summary="Перевірити, що старт рівно в момент завершення попереднього бронювання дозволений.",
            preconditions="Є бронювання 10:00–12:00.",
            steps=[
                Step(1, "Спробувати забронювати час 12:00; підтвердити.", "Конфлікту немає; бронювання створюється."),
            ],
        ),
        TestCase(
            tc_id="TC-026",
            title="Перегляд заброньованого часу (користувач)",
            summary="Перевірити екран розкладу бронювань для залу.",
            preconditions="Для залу існують записи в bookings.",
            steps=[
                Step(1, "На BookingScreen натиснути «Переглянути заброньований час».", "Відкривається екран розкладу; бронювання відсортовані за датою/часом."),
            ],
        ),
        TestCase(
            tc_id="TC-027",
            title="Перегляд розкладу: відсутні бронювання",
            summary="Перевірити повідомлення при порожньому розкладі.",
            preconditions="Для залу немає бронювань.",
            steps=[
                Step(1, "Відкрити екран розкладу для залу.", "Показано «Немає бронювань для цього залу.»"),
            ],
        ),
        TestCase(
            tc_id="TC-028",
            title="Адмін: завантаження списку залів",
            summary="Перевірити, що адмінський список залів завантажується без помилок.",
            preconditions="Адмін залогінений.",
            steps=[
                Step(1, "Відкрити AdminGymListScreen.", "Відображається список залів або повідомлення про відсутність; помилок немає."),
            ],
        ),
        TestCase(
            tc_id="TC-029",
            title="Адмін: видалення бронювання",
            summary="Перевірити видалення бронювання на екрані GymBookingsScreen.",
            preconditions="Адмін відкрив GymBookingsScreen; є хоча б 1 бронювання.",
            steps=[
                Step(1, "Натиснути іконку видалення на бронюванні.", "Бронювання видалено з Firestore; показано SnackBar «Бронювання видалено»."),
            ],
        ),
        TestCase(
            tc_id="TC-030",
            title="Адмін: видалення залу",
            summary="Перевірити видалення залу зі списку.",
            preconditions="Адмін на AdminGymListScreen; є хоча б 1 зал.",
            steps=[
                Step(1, "Натиснути іконку видалення на залі.", "Зал видалено з Firestore; показано SnackBar «Зал видалено успішно»."),
            ],
        ),
    ]

    wb = Workbook()
    # Remove default sheet
    wb.remove(wb.active)

    for tc in test_cases:
        ws = wb.create_sheet(title=tc.tc_id)
        render_test_case(ws, tc)

    out_path = "test_cases_30_sheets.xlsx"
    wb.save(out_path)


if __name__ == "__main__":
    main()
