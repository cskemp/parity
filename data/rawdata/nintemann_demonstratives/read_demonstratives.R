library(tidyverse)
library(here)

demonstratives_path <- here("data", "rawdata", "nintemann_demonstratives", "nintemann_demonstratives.csv")
langinfo_path <- here("data", "rawdata", "nintemann_demonstratives", "language_info.csv")

langinfo <- read_csv(langinfo_path) %>%
  rename(Language = language)

dmns <- read_csv(demonstratives_path) %>%
  filter(Type != "SI")  %>%  # drop spatial interrogatives
  filter(!str_detect(Type, "B")) %>%  # drop D1 B, D2 B, SI B, D3 B, D4 B
  select (-Modality) %>%
  # Clean Language column
  mutate(Language = str_replace(Language, "^\\[.*?\\]\\s*", "")) %>%  # Remove text in square brackets at start
  mutate(Language = str_replace(Language, "\\s*\\[[^]]*\\]$", "")) %>%  # Remove text in square brackets at end
  mutate(Language = str_replace(Language, "\\s*\\([^)]*\\)$", "")) %>%  # Remove text in parentheses at end
  mutate(Language = str_replace(Language, "\\s*\\([^)]*\\)$", "")) %>%  # Remove text in parentheses at end
  group_by(Language, Type, Relation, Region) %>%
  arrange(Word) %>%
  summarize(word_string = paste(Word, collapse = "|"), .groups = "drop") %>%  # combine all forms for a cell
  group_by(Language, Region) %>%
  mutate(word_string_type= as.integer(factor(word_string))) %>%
  mutate(count = length(unique(word_string_type))) %>%
  mutate(dlevel = length(unique(Type))) %>%
  mutate(cell_count = n()) %>%
  ungroup() %>%
  mutate(full = ifelse(cell_count == 3 * dlevel, TRUE, FALSE)) %>%
  # drop 26 incomplete systems leaving 194
  filter(full) %>%
  select(-full) %>%
  left_join(langinfo, by = "Language")

# Function to check if two structures are isomorphic
is_isomorphic <- function(struct1, struct2) {
  # First check if they have the same number of unique types
  if (length(unique(struct1)) != length(unique(struct2))) {
    return(FALSE)
  }

  # Create a mapping based on the pattern of word types
  # We'll create a canonical form by assigning new integers based on first occurrence
  canonize <- function(x) {
    # Create a mapping from each unique value to its order of first appearance
    first_occurrence <- match(unique(x), x)
    # Order the unique values by their first occurrence
    ordered_values <- unique(x)[order(first_occurrence)]
    # Create a mapping to sequential integers
    mapping <- setNames(seq_along(ordered_values), ordered_values)
    # Apply the mapping and return only the canonicalized values
    as.vector(mapping[as.character(x)])
  }

  # Convert both structures to their canonical form
  canon1 <- canonize(struct1)
  canon2 <- canonize(struct2)

  # The structures are isomorphic if their canonical forms are identical
  return(identical(canon1, canon2))
}

# Helper function to create a complete reversal permutation
create_reversal_permutation <- function(n_levels) {
  # Create a mapping from each level to its mirrored position
  levels <- paste0("D", 1:n_levels)
  mirrored_levels <- rev(levels)
  setNames(mirrored_levels, levels)
}

# Function to check if a system is symmetric (with respect to distance reversal transformation)

check_symmetry <- function(data) {
  # Convert tibble to data frame if needed
  if (inherits(data, "tbl_df")) {
    data <- as.data.frame(data)
  }

  # Get unique distance levels
  dlevels <- sort(unique(data$Type))
  n_levels <- length(dlevels)

  if (n_levels %in% 2:6) {
    # Create the reversal permutation
    perm_map <- create_reversal_permutation(n_levels)

    # Create the permuted system
    permuted_data <- data %>%
      mutate(Type = perm_map[Type])

    # Get patterns for original and permuted systems
    original_pattern <- data %>%
      arrange(Type, Relation) %>%
      pull(word_string_type)

    permuted_pattern <- permuted_data %>%
      arrange(Type, Relation) %>%
      pull(word_string_type)

    # Use is_isomorphic to compare the patterns
    return(is_isomorphic(original_pattern, permuted_pattern))
  } else {
    # For other numbers of levels, symmetry is not defined
    return(NA)
  }
}

# Function to check if a system is symmetric under relation permutations (Goal, Place, Source)
check_relation_symmetry <- function(data) {
  # Convert tibble to data frame if needed
  if (inherits(data, "tbl_df")) {
    data <- as.data.frame(data)
  }

  # Get unique relations
  relations <- sort(unique(data$Relation))
  n_relations <- length(relations)

  # If we don't have exactly 3 relations, return NA
  if (n_relations != 3) {
    return(NA)
  }

  # Get all permutations
  perms <- combinat::permn(relations)

  # For each permutation, check if the system structure remains the same
  for (perm in perms) {
    # Create the permuted system
    perm_map <- setNames(perm, relations)
    permuted_data <- data %>%
      mutate(Relation = perm_map[Relation])

    # Get patterns for original and permuted systems
    original_pattern <- data %>%
      arrange(Type, Relation) %>%
      pull(word_string_type)

    permuted_pattern <- permuted_data %>%
      arrange(Type, Relation) %>%
      pull(word_string_type)

    print(permuted_pattern)

    # If any permutation produces a non-isomorphic structure, the system is not relation-symmetric
    if (!is_isomorphic(original_pattern, permuted_pattern)) {
      return(FALSE)
    }
  }
  # If no permutation produced a non-isomorphic structure, the system is relation-symmetric
  return(TRUE)
}

# Add symmetry column
dmns <- dmns %>%
  group_by(Language, Region) %>%
  mutate(is_distance_symmetric = check_symmetry(cur_data())) %>%
  ungroup()

# Add relation symmetry column
dmns <- dmns %>%
  group_by(Language, Region) %>%
  #filter(Language == "Abau (Sepik, Upper)") %>%
  mutate(is_relation_symmetric = check_relation_symmetry(cur_data())) %>%
  ungroup() %>%
  write_csv(here("data", "nintemann_demonstratives.csv"))


