MudClub - The open source Rails platform to manage amateur sports clubs. (seasons, teams  athletes, coaches, etc.)

Started as a little personal project by a Spanish amateur basketball coach (yours truly Iván González Angullo) to handle his own team. Work has been progressing slowly over the years as time has allowed (this is a one man show with limited part-time dedication, I do have a family, and a job, and a basketball club to run, please be kind). Today it covers many of the basic needs of a basketball sports club and there are plenty of ideas to make it usable for others.

Check out the project wiki for a bit of documentation: https://github.com/iangullo/mudclub/wiki

Code is free to use by anybody. I do ask (humbly) that you do reach out to me to let me know if you are using it, how and any ideas for improvement or collaboration.

A first attempt at an automated installer - working for Linux systems only at the moment - can be found here: https://github.com/iangullo/mudclub-installer

DEPENDENCIES
==
* Ruby v3 / Rails 8
* PostgreSQL v13+ with unaccent extension.
* Node.js v16+
* Local storage of attachments & files.

LICENSE
==
* Affero GPL-3.0-only

TODO
==
* Improve management of statistics associated to events - excel export/import.
* Professional UI polishing.
* Service redundancy: webserver, database & storage
* Proper admin dashboard for the service - including backup/restore
