#!/bin/bash

# initialize PSQL variable
PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

# generate secret number to guess
SECRET_NUM=$((1 + RANDOM % 1000))

# prompt for username
printf "Enter your username: " 
read USERNAME

# lookup or create username in a single query
USERNAME_RESULT=$($PSQL "WITH ins AS (
  INSERT INTO users(username, games_played, best_game)
  VALUES('$USERNAME', 0, 1000)
  ON CONFLICT (username) DO NOTHING
  RETURNING username, games_played, best_game
)
SELECT * FROM ins
UNION ALL
SELECT username, games_played, best_game FROM users
WHERE username='$USERNAME' AND NOT EXISTS (SELECT 1 FROM ins)")

IFS='|' read USERNAME_READ GAMES_PLAYED BEST_GAME <<< "$USERNAME_RESULT"
declare -i GAMES_PLAYED=${GAMES_PLAYED:-0}
declare -i BEST_GAME=${BEST_GAME:-1000}

if (( GAMES_PLAYED == 0 )) && (( BEST_GAME == 1000 )); then
  HAS_PLAYED=false
  echo "Welcome, $USERNAME! It looks like this is your first time here."
else
  HAS_PLAYED=true
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi
  
# initialize number of guesses to 0
declare -i NUM_GUESSES=0
GUESS=""

# ask for guess
printf "Guess the secret number between 1 and 1000: " 
read GUESS

# WHILE guess NOT EQUAL secret number
while true; do
  # if not an int
  if [[ ! $GUESS =~ ^[0-9]+$ ]]; then
    printf "That is not an integer, guess again: "
    read GUESS || exit
    continue
  fi

  # increment guess counter
  NUM_GUESSES+=1

  # if the guess is the secret number
  if [[ $GUESS -eq $SECRET_NUM ]]; then
    break
  fi

  # if guess is lower
  if (( $GUESS < $SECRET_NUM )); then
    printf "It's higher than that, guess again: "
    read GUESS || exit
    continue
  fi

  # if higher
  if (( $GUESS > $SECRET_NUM )); then
    printf "It's lower than that, guess again: "
    read GUESS || exit
    continue
  fi
done
  
# print reward message with number of guesses
echo "You guessed it in $NUM_GUESSES tries. The secret number was $SECRET_NUM. Nice job!"
# update number of games played
GAMES_PLAYED+=1

if [[ $HAS_PLAYED == false ]] || (( NUM_GUESSES < BEST_GAME )); then
  $PSQL "UPDATE users SET games_played=$GAMES_PLAYED, best_game=$NUM_GUESSES WHERE username='$USERNAME'" > /dev/null
else
  $PSQL "UPDATE users SET games_played=$GAMES_PLAYED WHERE username='$USERNAME'" > /dev/null
fi