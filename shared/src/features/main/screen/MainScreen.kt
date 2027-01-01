package com.nidoham.libre.features.main.screen

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AutoStories
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.Create
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.PeopleAlt
import androidx.compose.material3.Icon
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.nidoham.libre.services.AccountType
import com.nidoham.libre.services.SupabaseProfileService

private enum class MainDestination(val label: String) {
    Discover("Discover"),
    Following("Following"),
    Saved("Saved"),
    Library("Library"),
    Creator("Creator"),
}

@Composable
fun MainScreen(modifier: Modifier = Modifier) {
    var selected by remember { mutableStateOf(MainDestination.Discover) }
    var accountType by remember { mutableStateOf<AccountType?>(null) }
    val profileService = remember { SupabaseProfileService() }

    LaunchedEffect(Unit) {
        profileService.fetchAccountType()
            .onSuccess { accountType = it }
            .onFailure { error ->
                println("Failed to fetch account type: ${error.message}")
            }
    }

    BoxWithConstraints(modifier = modifier.fillMaxSize()) {
        val desktop = maxWidth >= 840.dp

        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background,
        ) {
            if (desktop) {
                DesktopMainLayout(
                    selected = selected,
                    onSelected = { selected = it },
                    isAuthor = accountType == AccountType.Author,
                )
            } else {
                MobileMainLayout(
                    selected = selected,
                    onSelected = { selected = it },
                    isAuthor = accountType == AccountType.Author,
                )
            }
        }
    }
}

@Composable
private fun MobileMainLayout(
    selected: MainDestination,
    onSelected: (MainDestination) -> Unit,
    isAuthor: Boolean,
) {
    Column(Modifier.fillMaxSize()) {
        Box(
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth(),
            contentAlignment = Alignment.BottomEnd,
        ) {
            if (isAuthor) {
                FloatingActionButton(
                    onClick = { onSelected(MainDestination.Creator) },
                    modifier = Modifier.padding(16.dp),
                ) {
                    Icon(
                        imageVector = Icons.Filled.Add,
                        contentDescription = "Creator",
                    )
                }
            }
        }
        NavigationBar {
            MainDestination.entries
                .filterNot { it == MainDestination.Creator }
                .forEach { destination ->
                NavigationBarItem(
                    selected = selected == destination,
                    onClick = { onSelected(destination) },
                    icon = {
                        Icon(
                            imageVector = destination.icon(),
                            contentDescription = destination.label,
                        )
                    },
                    label = { Text(destination.label) },
                )
                }
        }
    }
}

@Composable
private fun DesktopMainLayout(
    selected: MainDestination,
    onSelected: (MainDestination) -> Unit,
    isAuthor: Boolean,
) {
    Row(Modifier.fillMaxSize()) {
        DesktopLeftNavigation(
            selected = selected,
            onSelected = onSelected,
            isAuthor = isAuthor,
        )
        Box(
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth(),
        )
    }
}

@Composable
private fun DesktopLeftNavigation(
    selected: MainDestination,
    onSelected: (MainDestination) -> Unit,
    isAuthor: Boolean,
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        modifier = Modifier
            .width(220.dp)
            .fillMaxSize(),
    ) {
        Column(
            modifier = Modifier.padding(vertical = 24.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(
                text = "Libre",
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.primary,
                modifier = Modifier.padding(horizontal = 24.dp, vertical = 12.dp),
            )
            MainDestination.entries
                .filter { it != MainDestination.Creator || isAuthor }
                .forEach { destination ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 12.dp)
                        .background(
                            color = if (selected == destination) {
                                MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
                            } else {
                                MaterialTheme.colorScheme.surface
                            },
                            shape = RoundedCornerShape(12.dp),
                        )
                        .clickable(
                            onClick = { onSelected(destination) },
                            role = Role.Button,
                        )
                        .padding(horizontal = 24.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.Start,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(
                        imageVector = destination.icon(),
                        contentDescription = null,
                        tint = if (selected == destination) {
                            MaterialTheme.colorScheme.primary
                        } else {
                            MaterialTheme.colorScheme.onSurfaceVariant
                        },
                        modifier = Modifier.size(24.dp),
                    )
                    Spacer(Modifier.width(12.dp))
                    Text(
                        text = destination.label,
                        color = if (selected == destination) {
                            MaterialTheme.colorScheme.primary
                        } else {
                            MaterialTheme.colorScheme.onSurfaceVariant
                        },
                        fontWeight = if (selected == destination) FontWeight.Bold else FontWeight.Normal,
                    )
                }
            }
        }
    }
}

private fun MainDestination.icon() = when (this) {
    MainDestination.Discover -> Icons.Filled.Explore
    MainDestination.Following -> Icons.Filled.PeopleAlt
    MainDestination.Saved -> Icons.Filled.Bookmark
    MainDestination.Library -> Icons.Filled.AutoStories
    MainDestination.Creator -> Icons.Filled.Create
}
