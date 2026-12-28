# transition_infrastructure_source_reference_json_file

The port `source::reference` of the transitions as a file of JSON: it reads `reference.json` of a
machine generation, adding `.json` to the record `reference` the application names, the record of every port and scope of its tree with its description, its
settings, its adapters and the instances of the machine, and builds the reference of the domain
from it. A value of a setting and a default stay the text of their JSON, and a default of a setting
that is required is none. The channels an adapter offers realizations in, `realizations`, are read and
left out, since no use case names them.
