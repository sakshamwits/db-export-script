#!/bin/bash

# Database 1 configuration (source)
DB1_HOST=""
DB1_PORT=""
DB1_NAME=""
DB1_USER=""
DB1_PASSWORD=""

# Database 2 configuration (destination)
DB2_HOST=""
DB2_PORT=""
DB2_NAME=""
DB2_USER=""
DB2_PASSWORD=""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') - $1"
}

# Error handling function
error_exit() {
    echo -e "${RED}$(date '+%Y-%m-%d %H:%M:%S') - ERROR: $1${NC}" >&2
    exit 1
}

# Check if required commands are available
check_commands() {
    for cmd in pg_dump psql; do
        if ! command -v $cmd &> /dev/null; then
            error_exit "$cmd is not installed. Please install PostgreSQL client tools."
        fi
    done
}

# Test database connections
test_connections() {
    log "Testing connection to source database..."
    export PGPASSWORD="$DB1_PASSWORD"
    if ! psql -h "$DB1_HOST" -p "$DB1_PORT" -U "$DB1_USER" -d "$DB1_NAME" -c "SELECT 1;" &> /dev/null; then
        error_exit "Failed to connect to source database"
    fi
    log "Source Database connection successful"

    log "Testing connection to destination database..."
    export PGPASSWORD="$DB2_PASSWORD"
    if ! psql -h "$DB2_HOST" -p "$DB2_PORT" -U "$DB2_USER" -d "$DB2_NAME" -c "SELECT 1;" &> /dev/null; then
        error_exit "Failed to connect to destination database"
    fi
    log "Destination Database connection successful"
}

# Export and import data
export_import_data() {
    local timestamp=$(date '+%Y%m%d_%H%M%S')
    local dump_file="db_dump_${timestamp}.sql"
    
    log "Starting data export from source database..."
    export PGPASSWORD="$DB1_PASSWORD"
    
    if ! pg_dump -h "$DB1_HOST" -p "$DB1_PORT" -U "$DB1_USER" -d "$DB1_NAME" \
        --no-owner \
        --no-acl \
        --inserts \
        --file "$dump_file"; then
        error_exit "Failed to create database dump"
    fi

    log "Data exported successfully to $dump_file"
    log "Starting data import to destination database..."

    export PGPASSWORD="$DB2_PASSWORD"
    if ! psql -h "$DB2_HOST" -p "$DB2_PORT" -U "$DB2_USER" -d "$DB2_NAME" -f "$dump_file"; then
        error_exit "Failed to import data to destination database"
    fi

    log "Data imported successfully"
    
    # Optional: Keep the dump file for record, or uncomment next line to remove it
    # rm "$dump_file"
}

# Main execution
main() {
    log "${GREEN}Starting database export/import process${NC}"
    log "${YELLOW}Source: ${DB1_HOST}:${DB1_PORT}/${DB1_NAME}${NC}"
    log "${YELLOW}Destination: ${DB2_HOST}:${DB2_PORT}/${DB2_NAME}${NC}"
    echo

    check_commands
    test_connections
    export_import_data

    log "${GREEN}Data transfer completed successfully!${NC}"
    log "Note: Source database remains completely unchanged"
}

# Run main function
main "$@"