"use client";

import { useI18n } from "@/lib/i18n";

// Google Play links here from the app's Data safety section
const content = {
  uz: {
    title: "HomeMed hisobini o'chirish",
    steps: [
      "HomeMed (Homemed.uz) ilovasini oching va hisobingizga kiring.",
      "Pastdagi \"Profil\" bo'limiga o'ting.",
      "\"Hisobni o'chirish\" tugmasini bosing va \"O'chirish\" bilan tasdiqlang.",
    ],
    noApp: "Ilovaga kira olmasangiz, hisobingiz ochilgan raqamdan qo'ng'iroq qilib, hisobni o'chirishni so'rang:",
    erasedTitle: "Darhol o'chiriladi",
    erased: "Ism, familiya, telefon raqami, tug'ilgan sana, jins va profil rasmi. Ularni tiklab bo'lmaydi.",
    keptTitle: "Saqlanib qoladi",
    kept: "Arizalar matni, ularga yuklangan fayllar va to'lov yozuvlari tibbiy va moliyaviy hujjat sifatida qonunchilikda belgilangan muddat davomida saqlanadi. Ariza va fayllarni ham o'chirishni shu raqam orqali so'rashingiz mumkin.",
    privacy: "Maxfiylik siyosati",
  },
  ru: {
    title: "Удаление аккаунта HomeMed",
    steps: [
      "Откройте приложение HomeMed (Homemed.uz) и войдите в аккаунт.",
      "Перейдите в раздел «Профиль» внизу экрана.",
      "Нажмите «Удалить аккаунт» и подтвердите кнопкой «Удалить».",
    ],
    noApp: "Если войти в приложение не получается, позвоните с номера, на который открыт аккаунт, и попросите удалить его:",
    erasedTitle: "Удаляется сразу",
    erased: "Имя, фамилия, номер телефона, дата рождения, пол и фото профиля. Восстановить их нельзя.",
    keptTitle: "Сохраняется",
    kept: "Тексты заявок, загруженные к ним файлы и записи о платежах хранятся как медицинские и финансовые документы в течение срока, установленного законодательством. Попросить удалить заявки и файлы можно по этому же номеру.",
    privacy: "Политика конфиденциальности",
  },
  en: {
    title: "Delete your HomeMed account",
    steps: [
      "Open the HomeMed (Homemed.uz) app and log in.",
      "Go to the Profile tab at the bottom.",
      "Tap \"Delete account\" and confirm with \"Delete\".",
    ],
    noApp: "If you cannot log in to the app, call from the phone number of your account and ask us to delete it:",
    erasedTitle: "Erased immediately",
    erased: "First and last name, phone number, date of birth, gender and profile photo. They cannot be restored.",
    keptTitle: "Kept",
    kept: "Request texts, the files attached to them and payment records are kept as medical and financial documents for the period set by law. You can ask us to delete requests and files at the same number.",
    privacy: "Privacy policy",
  },
};

export default function DeleteAccountPage() {
  const { lang } = useI18n();
  const c = content[lang];

  return (
    <section className="bg-white">
      <div className="container-main py-8 max-w-3xl text-gray-text leading-relaxed">
        <h1 className="text-3xl sm:text-4xl font-bold text-dark">{c.title}</h1>
        <ol className="mt-8 list-decimal pl-6 space-y-2">
          {c.steps.map((step) => (
            <li key={step}>{step}</li>
          ))}
        </ol>
        <p className="mt-6">
          {c.noApp}{" "}
          <a className="underline" href="tel:+998900330919">
            +998 90 033 09 19
          </a>
        </p>
        <h2 className="mt-8 text-xl font-bold text-dark">{c.erasedTitle}</h2>
        <p className="mt-2">{c.erased}</p>
        <h2 className="mt-8 text-xl font-bold text-dark">{c.keptTitle}</h2>
        <p className="mt-2">{c.kept}</p>
        <p className="mt-8">
          <a className="underline" href="/privacy">
            {c.privacy}
          </a>
        </p>
      </div>
    </section>
  );
}
