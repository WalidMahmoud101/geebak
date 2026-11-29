package com.nabd.money

import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.nabd.money.ui.i18n.Language
import com.nabd.money.util.Dates
import com.nabd.money.util.Money
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import java.time.LocalDate

@RunWith(AndroidJUnit4::class)
@Config(sdk = [34])
class LanguageTest {
    private val app get() = ApplicationProvider.getApplicationContext<NabdApp>()

    @After fun reset() {
        app.settings.setLanguage("ar")
        Language.current = "ar"
    }

    @Test fun translatesLabelsAndInterpolatedCountsWithoutChangingArabicData() {
        Language.initialize(app)
        assertEquals("العمليات", Language.translate("العمليات"))
        app.settings.setLanguage("en")
        Language.current = app.settings.language.value
        assertEquals("Transactions", Language.translate("العمليات"))
        assertEquals("3 transactions recorded", Language.translate("اتسجل 3 عملية"))
        assertEquals("Car", Language.translate("العربية"))
        assertEquals("Groceries", Language.translate("بقالة"))
        assertEquals("Company funds you hold", Language.translate("فلوس الشركة معاك (عهدة)"))
        assertEquals("My own merchant", Language.translate("My own merchant"))
        assertTrue(Money.fmt(20.0).contains("EGP"))
        assertEquals("July 3, 2026", Dates.date(Dates.toEpoch(LocalDate.of(2026, 7, 3))))
    }
}
