#!/bin/bash

# =============================================================================
# Script  : update_sig_conf.sh
# Purpose : Interactively update a specific line in sig.conf based on user
#           input. The user provides Component, Scale, View, and Count.
#           The script finds the matching line (by View + Component) and
#           updates the Scale and Count values in that line.
# =============================================================================

# ---------------------------------------------------------------------------
# CONFIGURATION
# ---------------------------------------------------------------------------
CONF_FILE="sig.conf"          # Path to the configuration file

# ---------------------------------------------------------------------------
# COLOR CODES — used to make output easier to read in the terminal
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ---------------------------------------------------------------------------
# FUNCTION: print_banner
# Prints a welcome banner when the script starts.
# ---------------------------------------------------------------------------
print_banner() {
    echo ""
    echo -e "${CYAN}${BOLD}=================================================${RESET}"
    echo -e "${CYAN}${BOLD}       sig.conf Interactive Updater Tool         ${RESET}"
    echo -e "${CYAN}${BOLD}=================================================${RESET}"
    echo ""
}

# ---------------------------------------------------------------------------
# FUNCTION: check_conf_file
# Checks whether sig.conf exists before doing anything.
# If the file is missing, there's nothing to update — exit early.
# ---------------------------------------------------------------------------
check_conf_file() {
    if [[ ! -f "$CONF_FILE" ]]; then
        echo -e "${RED}ERROR: Configuration file '$CONF_FILE' not found!${RESET}"
        echo -e "Please make sure '$CONF_FILE' exists in the same directory as this script."
        exit 1
    fi
}

# ---------------------------------------------------------------------------
# FUNCTION: get_component
# Asks the user to enter a Component Name.
# Valid options: INGESTOR, JOINER, WRANGLER, VALIDATOR
# Keeps asking until a valid value is entered.
# ---------------------------------------------------------------------------
get_component() {
    local valid_options=("INGESTOR" "JOINER" "WRANGLER" "VALIDATOR")

    while true; do
        echo -e "${YELLOW}${BOLD}[1] Component Name${RESET}"
        echo -e "    Valid options: ${BOLD}INGESTOR / JOINER / WRANGLER / VALIDATOR${RESET}"
        read -rp "    Enter Component: " COMPONENT

        # Convert to uppercase so input is case-insensitive
        COMPONENT="${COMPONENT^^}"

        # Check if the entered value is in the valid list
        for opt in "${valid_options[@]}"; do
            if [[ "$COMPONENT" == "$opt" ]]; then
                echo -e "    ${GREEN}✔ Component accepted: $COMPONENT${RESET}\n"
                return   # Valid — exit the function
            fi
        done

        # If we reach here, the value was invalid
        echo -e "    ${RED}✘ Invalid input! Please enter one of: INGESTOR, JOINER, WRANGLER, VALIDATOR${RESET}\n"
    done
}

# ---------------------------------------------------------------------------
# FUNCTION: get_scale
# Asks the user to enter a Scale value.
# Valid options: MID, HIGH, LOW
# Keeps asking until a valid value is entered.
# ---------------------------------------------------------------------------
get_scale() {
    local valid_options=("MID" "HIGH" "LOW")

    while true; do
        echo -e "${YELLOW}${BOLD}[2] Scale${RESET}"
        echo -e "    Valid options: ${BOLD}MID / HIGH / LOW${RESET}"
        read -rp "    Enter Scale: " SCALE

        SCALE="${SCALE^^}"

        for opt in "${valid_options[@]}"; do
            if [[ "$SCALE" == "$opt" ]]; then
                echo -e "    ${GREEN}✔ Scale accepted: $SCALE${RESET}\n"
                return
            fi
        done

        echo -e "    ${RED}✘ Invalid input! Please enter one of: MID, HIGH, LOW${RESET}\n"
    done
}

# ---------------------------------------------------------------------------
# FUNCTION: get_view
# Asks the user to enter a View.
# Valid options: Auction, Bid
# Internally maps:
#   Auction → vdopiasample
#   Bid     → vdopiasample-bid
# ---------------------------------------------------------------------------
get_view() {
    while true; do
        echo -e "${YELLOW}${BOLD}[3] View${RESET}"
        echo -e "    Valid options: ${BOLD}Auction / Bid${RESET}"
        read -rp "    Enter View: " VIEW_INPUT

        # Capitalize first letter, lowercase rest — normalizes input like
        # "auction", "AUCTION", "Auction" all to "Auction"
        VIEW_INPUT="$(echo "$VIEW_INPUT" | awk '{print toupper(substr($0,1,1)) tolower(substr($0,2))}')"

        if [[ "$VIEW_INPUT" == "Auction" ]]; then
            VIEW_KEY="vdopiasample"         # The actual value written in the conf file
            echo -e "    ${GREEN}✔ View accepted: Auction → '$VIEW_KEY'${RESET}\n"
            return
        elif [[ "$VIEW_INPUT" == "Bid" ]]; then
            VIEW_KEY="vdopiasample-bid"
            echo -e "    ${GREEN}✔ View accepted: Bid → '$VIEW_KEY'${RESET}\n"
            return
        else
            echo -e "    ${RED}✘ Invalid input! Please enter either: Auction or Bid${RESET}\n"
        fi
    done
}

# ---------------------------------------------------------------------------
# FUNCTION: get_count
# Asks the user to enter a Count (single digit: 0–9).
# Keeps asking until a valid single digit number is entered.
# ---------------------------------------------------------------------------
get_count() {
    while true; do
        echo -e "${YELLOW}${BOLD}[4] Count${RESET}"
        echo -e "    Valid options: ${BOLD}A single digit number (0-9)${RESET}"
        read -rp "    Enter Count: " COUNT

        # Regex check: must be exactly one character, and that character must
        # be a digit between 0 and 9
        if [[ "$COUNT" =~ ^[0-9]$ ]]; then
            echo -e "    ${GREEN}✔ Count accepted: $COUNT${RESET}\n"
            return
        else
            echo -e "    ${RED}✘ Invalid input! Count must be a single digit (0–9)${RESET}\n"
        fi
    done
}

# ---------------------------------------------------------------------------
# FUNCTION: show_summary
# Displays a summary of what the user entered before making changes.
# This gives the user a chance to review before the file is modified.
# ---------------------------------------------------------------------------
show_summary() {
    echo -e "${CYAN}${BOLD}--- Input Summary ---${RESET}"
    echo -e "  Component : ${BOLD}$COMPONENT${RESET}"
    echo -e "  Scale     : ${BOLD}$SCALE${RESET}"
    echo -e "  View      : ${BOLD}$VIEW_INPUT ($VIEW_KEY)${RESET}"
    echo -e "  Count     : ${BOLD}$COUNT${RESET}"
    echo ""
}

# ---------------------------------------------------------------------------
# FUNCTION: update_conf
# The core logic of the script.
#
# HOW IT WORKS:
#   - A line in sig.conf looks like:
#       vdopiasample ; MID ; INGESTOR ; ETL ; vdopia-etl=3
#
#   - We identify the TARGET line using two fixed identifiers:
#       1. VIEW_KEY   (e.g. vdopiasample or vdopiasample-bid)
#       2. COMPONENT  (e.g. INGESTOR)
#
#   - Once the correct line is found, we UPDATE two fields in it:
#       1. Scale  (field 2, separated by " ; ")
#       2. Count  (the digit after "vdopia-etl=")
#
#   - We use `awk` to do the find-and-replace:
#       - FS (field separator) is set to " ; " so fields are split cleanly
#       - Field 1 = view, Field 2 = scale, Field 3 = component
#       - When $1 == VIEW_KEY AND $3 == COMPONENT → update $2 (scale)
#         and use sub() to replace the digit after "vdopia-etl="
#
#   - The result is written to a temp file, then moved back to sig.conf
#     to safely overwrite the original (avoids corruption if interrupted).
# ---------------------------------------------------------------------------
update_conf() {
    local tmp_file=$(mktemp)   # Create a safe temporary file

    # Check if the target line actually exists before attempting update
    # grep -F treats the pattern as a plain string (no regex interpretation)
    if ! grep -qF "$VIEW_KEY" "$CONF_FILE" | grep -q "$COMPONENT" 2>/dev/null; then
        # Fallback check using awk
        local match_count
        match_count=$(awk -F' ; ' -v vk="$VIEW_KEY" -v comp="$COMPONENT" \
            '$1 == vk && $3 == comp' "$CONF_FILE" | wc -l)

        if [[ "$match_count" -eq 0 ]]; then
            echo -e "${RED}ERROR: No matching line found in '$CONF_FILE' for:${RESET}"
            echo -e "  View Key  : $VIEW_KEY"
            echo -e "  Component : $COMPONENT"
            echo -e "\n${YELLOW}Please check the conf file and try again.${RESET}"
            rm -f "$tmp_file"
            exit 1
        fi
    fi

    # Use awk to process each line of the conf file:
    #   - If the line matches our target (by view AND component), update it
    #   - All other lines are printed unchanged
    awk -F' ; ' \
        -v vk="$VIEW_KEY" \
        -v comp="$COMPONENT" \
        -v scale="$SCALE" \
        -v cnt="$COUNT" \
        'BEGIN { OFS=" ; " }          # Output fields also separated by " ; "
        $1 == vk && $3 == comp {      # Match the correct line
            $2 = scale                # Update field 2 (Scale)
            # Replace the digit after "vdopia-etl=" in field 5 with new count
            sub(/vdopia-etl=[0-9]/, "vdopia-etl=" cnt, $5)
            print                     # Print updated line
            next                      # Move to next line (skip default print)
        }
        { print }                     # Print all non-matching lines unchanged
        ' "$CONF_FILE" > "$tmp_file"

    # Show the user what the updated line looks like
    echo -e "${CYAN}${BOLD}--- Updated Line Preview ---${RESET}"
    awk -F' ; ' -v vk="$VIEW_KEY" -v comp="$COMPONENT" \
        '$1 == vk && $3 == comp { print "  " $0 }' "$tmp_file"
    echo ""

    # Move the temp file over the original conf file
    mv "$tmp_file" "$CONF_FILE"

    echo -e "${GREEN}${BOLD}✔ '$CONF_FILE' updated successfully!${RESET}"
}

# ---------------------------------------------------------------------------
# FUNCTION: show_conf
# Prints the entire conf file after the update so the user can verify
# all lines and confirm only one line was changed.
# ---------------------------------------------------------------------------
show_conf() {
    echo ""
    echo -e "${CYAN}${BOLD}--- Current state of $CONF_FILE ---${RESET}"
    echo ""
    # Number the lines for easy reference
    cat -n "$CONF_FILE"
    echo ""
}

# =============================================================================
# MAIN EXECUTION FLOW
# =============================================================================

print_banner

# Step 1: Verify conf file exists
check_conf_file

echo -e "${BOLD}Please provide the following inputs (validation is enforced):${RESET}\n"

# Step 2: Collect all 4 inputs from the user
get_component
get_scale
get_view
get_count

# Step 3: Show the user what they entered
show_summary

# Step 4: Ask for confirmation before modifying the file
read -rp "$(echo -e "${YELLOW}Proceed with update? (y/n): ${RESET}")" CONFIRM
echo ""

if [[ "${CONFIRM,,}" != "y" ]]; then
    echo -e "${RED}Update cancelled by user. No changes were made.${RESET}"
    exit 0
fi

# Step 5: Perform the update
update_conf

# Step 6: Display the updated file
show_conf
