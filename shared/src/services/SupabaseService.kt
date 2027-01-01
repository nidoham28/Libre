package com.nidoham.libre.services

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.functions.Functions
import io.github.jan.supabase.postgrest.Postgrest

object SupabaseService {
    private const val DEFAULT_SUPABASE_URL = "https://dxevxrmoeudjhqjhrwvw.supabase.co"
    private const val DEFAULT_SUPABASE_PUBLISHABLE_KEY =
        "sb_publishable_2JofXTBaq7-Kapbb-vNWCQ_o5gIbfc0"

    private var initializedClient: SupabaseClient? = null
    private var initializedUrl: String? = null
    private var initializedPublishableKey: String? = null

    val client: SupabaseClient
        get() = checkNotNull(initializedClient) {
            "SupabaseService must be initialized before accessing its client."
        }

    fun initialize(
        supabaseUrl: String = DEFAULT_SUPABASE_URL,
        supabasePublishableKey: String = DEFAULT_SUPABASE_PUBLISHABLE_KEY,
    ) {
        require(supabaseUrl.isNotBlank()) { "Supabase URL must not be blank." }
        require(supabasePublishableKey.isNotBlank()) {
            "Supabase publishable key must not be blank."
        }

        if (initializedClient != null) {
            check(initializedUrl == supabaseUrl && initializedPublishableKey == supabasePublishableKey) {
                "SupabaseService has already been initialized with a different configuration."
            }
            return
        }

        val client = createSupabaseClient(
            supabaseUrl = supabaseUrl,
            supabaseKey = supabasePublishableKey,
        ) {
            install(Auth)
            install(Postgrest)
            install(Functions)
        }
        initializedUrl = supabaseUrl
        initializedPublishableKey = supabasePublishableKey
        initializedClient = client
    }
}
