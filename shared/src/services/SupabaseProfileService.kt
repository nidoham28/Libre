package com.nidoham.libre.services

import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.postgrest.from
import io.github.jan.supabase.postgrest.postgrest
import io.github.jan.supabase.postgrest.query.Columns
import kotlinx.coroutines.CancellationException

enum class AccountType {
    Consume,
    Author,
}

class SupabaseProfileService {
    suspend fun fetchAccountType(): Result<AccountType> =
        try {
            val client = SupabaseService.client
            val uid = client.auth.currentSessionOrNull()?.user?.id
                ?: throw IllegalStateException("No authenticated user session.")
            val result = client.from("user_profile")
                .select(columns = Columns.list("account_type")) {
                    filter {
                        eq("uid", uid)
                    }
                }
            val accountType = ACCOUNT_TYPE_PATTERN.find(result.data)?.groupValues?.get(1)
            Result.success(
                when (accountType) {
                    "consume" -> AccountType.Consume
                    "author" -> AccountType.Author
                    else -> throw IllegalStateException("Invalid or missing account_type.")
                },
            )
        } catch (exception: CancellationException) {
            throw exception
        } catch (exception: Exception) {
            Result.failure(exception)
        }

    private companion object {
        val ACCOUNT_TYPE_PATTERN =
            Regex("\"account_type\"\\s*:\\s*\"([^\"]+)\"")
    }
}
