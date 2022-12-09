# mix run priv/repo/seeds/*<filename>.exs
for attrs <- [%{title: "Improv Shows",
                description: "Improv Shows",
                position: 110
               },
              %{title: "Improv Classes and Workshops",
                description: "Improv Classes and Workshops",
                position: 130
              },
              %{title: "Improv Discussion",
                description: "Improv Discussion",
                position: 150
              },
              %{title: "Stand-Up Shows",
                description: "Stand-Up Shows",
                position: 310
               },
              %{title: "Stand-Up Classes and Workshops",
                description: "Stand-Up Classes and Workshops",
                position: 330
              },
              %{title: "Stand-Up Discussion",
                description: "Stand-Up Discussion",
                position: 350
              },
              %{title: "General Discussion",
                description: "General Discussion",
                position: 550
              },
              %{title: "Mics and Chairs Help and Discussion",
                description: "Mics and Charis Help Discussion",
                position: 850
              }
             ] do
    {:ok, _} = Macs.Forum.create_topic_category(attrs)
end

# Macs.Forum.TopicCategory.changeset(%Macs.Forum.TopicCategory{},(%{title: "Improv Shows"}))

