package de.schepel.schplitt.appactions

import androidx.annotation.RequiresApi
import androidx.appfunctions.AppFunctionDeclaration
import androidx.appfunctions.AppFunctionDeniedException
import androidx.appfunctions.AppFunctionElementNotFoundException
import androidx.appfunctions.AppFunctionInvalidArgumentException
import androidx.appfunctions.AppFunctionSerializable
import androidx.appfunctions.AppFunctionService
import androidx.appfunctions.AppFunctionServiceEntryPoint
import de.schepel.schplitt.AppActionsBridge

/** A group of the user's and what they get back (positive) or owe (negative). */
@AppFunctionSerializable(isDescribedByKDoc = true)
data class GroupBalance(
    /** The group's name. */
    val name: String,
    /** The group's currency, an ISO 4217 code such as EUR. */
    val currency: String,
    /** The user's balance in the group's currency, such as "-12.50": positive gets money back, negative owes. */
    val balance: String,
)

/** An expense Schplitt recorded. */
@AppFunctionSerializable(isDescribedByKDoc = true)
data class RecordedExpense(
    /** The group it was recorded in. */
    val group: String,
    /** What it was for. */
    val title: String,
    /** The amount, such as "42.50". */
    val amount: String,
    /** The currency, an ISO 4217 code. */
    val currency: String,
    /** How many members share it equally, the user included. */
    val sharedBy: Int,
)

/**
 * Schplitt shares expenses within groups of people, such as a trip or a
 * shared flat (ADR 0012). The functions work on the device, also offline;
 * the app syncs them later.
 */
@RequiresApi(36)
@AppFunctionServiceEntryPoint(
    serviceName = "SchplittAppFunctionService",
    appFunctionXmlFileName = "schplitt_app_functions",
)
abstract class BaseSchplittAppFunctionService : AppFunctionService() {
    /**
     * Lists the user's Schplitt groups with what the user gets back or owes in each.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun listGroups(): List<GroupBalance> =
        (run("listGroups", emptyMap()) as List<*>).map { groupBalance(it) }

    /**
     * Tells what the user gets back or owes in one Schplitt group.
     *
     * @param group The group's name, or part of it; leave it out if the user has only one group.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun getBalance(group: String?): GroupBalance =
        groupBalance(run("getBalance", mapOf("group" to group)))

    /**
     * Records an expense in Schplitt that the user paid and that everyone in
     * the group shares equally, dated today. Other payers, splits or
     * currencies need the app.
     *
     * @param title What it was for, such as "Pizza".
     * @param amount The amount in the group's currency, such as "42.50".
     * @param group The group's name, or part of it; leave it out if the user has only one group.
     * @param note An optional note.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun addExpense(
        title: String,
        amount: String,
        group: String?,
        note: String?,
    ): RecordedExpense {
        val answer = run(
            "addExpense",
            mapOf("title" to title, "amount" to amount, "group" to group, "note" to note),
        ) as Map<*, *>
        return RecordedExpense(
            group = answer["group"] as String,
            title = answer["title"] as String,
            amount = answer["amount"] as String,
            currency = answer["currency"] as String,
            sharedBy = (answer["sharedBy"] as Number).toInt(),
        )
    }

    private suspend fun run(method: String, arguments: Map<String, Any?>): Any? =
        try {
            AppActionsBridge.call(this, method, arguments)
        } catch (failed: AppActionsBridge.ActionFailed) {
            throw when (failed.code) {
                "not_found" -> AppFunctionElementNotFoundException(failed.message ?: failed.code)
                // The user's or the group's level for AI agents (ADR 0012).
                "not_allowed" -> AppFunctionDeniedException(failed.message ?: failed.code)
                else -> AppFunctionInvalidArgumentException(failed.message ?: failed.code)
            }
        }

    private fun groupBalance(value: Any?): GroupBalance {
        val map = value as Map<*, *>
        return GroupBalance(
            name = map["name"] as String,
            currency = map["currency"] as String,
            balance = map["balance"] as String,
        )
    }
}
