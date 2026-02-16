# frozen_string_literal: true

class RubyCodeParser
  module Strategies
    module Prompts
      # PromptTemplates provides structured prompts for design principle validation
      module PromptTemplates
        # Get prompt template for a specific principle
        # @param principle [Symbol] The design principle type
        # @param context [Hash] Context information (violation, code, etc.)
        # @return [String] The formatted prompt
        def self.for(principle, context = {})
          template_method = "prompt_for_#{principle}"
          if respond_to?(template_method)
            send(template_method, context)
          else
            generic_principle_prompt(principle, context)
          end
        end

        # Get principle description
        # @param principle [Symbol] The design principle type
        # @return [Hash] Description with name, description, signs, examples
        def self.principle_description(principle)
          descriptions[principle.to_s.downcase.to_sym] || generic_description(principle)
        end

        private

        # ==========================================================================
        # Individual Principle Prompts
        # ==========================================================================

        def self.prompt_for_srp(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Single Responsibility Principle (SRP)
            A class should have one, and only one, reason to change. This means a class should have only one job or responsibility.

            ### Signs of SRP Violation:
            - Class has many methods (typically >7-10 methods)
            - Class has multiple distinct responsibilities that can be categorized
            - Class name is generic or includes "Manager", "Controller", "Handler", "Utils"
            - Methods operate on different sets of instance variables
            - Class instantiates many different types of objects
            - High complexity with deep nesting and multiple concerns

            ### Common Examples:
            - A User class that handles authentication, email sending, database logging, and profile management
            - An Order class that processes payment, sends confirmation email, updates inventory, and generates invoice
            - A Report class that fetches data, formats it, exports to multiple formats, and emails it

            ## Violation Analysis
            Analyze the following code for SRP violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential SRP concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of why this is or isn't an SRP violation (2-3 sentences)",
              "suggested_refactor": "Brief description of the refactoring approach (1-2 sentences)",
              "impact": [
                "First specific negative impact of this violation",
                "Second specific negative impact"
              ],
              "refactoring_steps": [
                "Step 1: Extract [specific responsibility] into [ClassName]",
                "Step 2: Move [specific methods] to the new class",
                "Step 3: Update original class to delegate to new class"
              ],
              "benefits": [
                "First specific benefit of the refactoring",
                "Second specific benefit"
              ],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }

            Be specific and actionable in your recommendations.
          PROMPT
        end

        def self.prompt_for_ocp(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Open/Closed Principle (OCP)
            Software entities should be open for extension but closed for modification. This means you should be able to add new functionality without changing existing code.

            ### Signs of OCP Violation:
            - Type-checking conditionals (is_a?, kind_of?, case/when on class type)
            - Large if/elsif/else chains checking object types
            - Frequent modifications needed to add new types/behaviors
            - Hard-coded references to concrete classes

            ### Common Examples:
            - Payment processor with case statement checking payment_type
            - Report generator with if/elsif checking report_format
            - Notification system with conditionals for each notification type

            ## Violation Analysis
            Analyze the following code for OCP violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential OCP concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of why this is or isn't an OCP violation",
              "suggested_refactor": "Brief description of the refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Create a base [ClassName] or interface",
                "Step 2: Extract each type into its own subclass",
                "Step 3: Replace conditionals with polymorphism"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_lsp(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Liskov Substitution Principle (LSP)
            Subtypes must be substitutable for their base types. If S is a subtype of T, then objects of type T may be replaced with objects of type S without breaking the program.

            ### Signs of LSP Violation:
            - Subclass throws exceptions that parent class doesn't throw
            - Subclass returns different types than parent
            - Subclass has stricter preconditions than parent
            - Subclass provides weaker postconditions than parent
            - Overridden methods with completely different behavior

            ### Common Examples:
            - Penguin subclass of Bird that cannot fly (but bird.fly exists)
            - Square subclass of Rectangle that breaks width/height behavior
            - ReadOnlyFile subclass of File that throws error on write

            ## Violation Analysis
            Analyze the following code for LSP violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential LSP concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the LSP concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Create separate interfaces/protocols for different behaviors",
                "Step 2: Move problematic subclass to appropriate hierarchy",
                "Step 3: Use composition instead of inheritance where appropriate"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_isp(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Interface Segregation Principle (ISP)
            Clients should not be forced to depend on methods they don\'t use. Many client-specific interfaces are better than one general-purpose interface.

            ### Signs of ISP Violation:
            - Modules/interfaces with many methods (>6-8 is suspect)
            - Implementing classes that throw NotImplementedError for methods
            - Clients using only a small subset of an interface's methods
            - "Fat" interfaces that try to cover all use cases

            ### Common Examples:
            - Worker interface with work(), eat(), sleep(), commute()
            - Printer interface with print(), scan(), fax(), email(), copy()
            - Database interface with 20+ methods for all possible operations

            ## Violation Analysis
            Analyze the following code for ISP violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Module: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential ISP concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the ISP concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Identify groups of related methods used together",
                "Step 2: Split into smaller, focused interfaces/modules",
                "Step 3: Have classes include only interfaces they need"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_dip(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Dependency Inversion Principle (DIP)
            Depend on abstractions, not concretions. High-level modules should not depend on low-level modules; both should depend on abstractions.

            ### Signs of DIP Violation:
            - Direct instantiation of concrete classes with .new
            - High-level classes depending directly on low-level implementation
            - Tight coupling to specific libraries or frameworks
            - Difficulty swapping implementations

            ### Common Examples:
            - Controller directly instantiating Database connection
            - Service creating its own HTTP client
            - Class directly instantiating logger, emailer, payment processor

            ## Violation Analysis
            Analyze the following code for DIP violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential DIP concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the DIP concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Define an interface/protocol for the dependency",
                "Step 2: Pass dependency via constructor or setter",
                "Step 3: Use dependency injection container or manual injection"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_law_of_demeter(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Law of Demeter
            Don\'t talk to strangers. Only talk to your immediate friends. An object should only invoke methods on:
            1. Itself
            2. Its parameters
            3. Objects it creates
            4. Its direct component objects

            ### Signs of Law of Demeter Violation:
            - Long method chains (a.b.c.d.e)
            - Deep navigation of object graphs
            - Knowledge of internal structure of other objects
            - Tight coupling to object relationships

            ### Common Examples:
            - user.account.settings.theme (should be user.theme)
            - order.customer.address.zip_code (should be order.delivery_zip_code)
            - car.engine.piston.stroke_length (violates encapsulation)

            ## Violation Analysis
            Analyze the following code for Law of Demeter violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential Law of Demeter concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the Law of Demeter concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Add a delegate method on the intermediate object",
                "Step 2: Move the logic to the class that owns the data",
                "Step 3: Consider if the chain reveals misplaced responsibility"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_dry(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Don\'t Repeat Yourself (DRY)
            Every piece of knowledge must have a single, unambiguous, authoritative representation within a system.

            ### Signs of DRY Violation:
            - Similar code structures in multiple places
            - Duplicated logic across methods or classes
            - Copy-pasted code with minor variations
            - Same expressions calculated multiple times

            ### Common Examples:
            - Similar validation code in multiple methods
            - Same database query pattern in different places
            - Repeated error handling logic
            - Duplicated formatting/parsing code

            ## Violation Analysis
            Analyze the following code for DRY violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential DRY concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the DRY concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Extract common logic into a shared method or module",
                "Step 2: Parameterize differences to make code reusable",
                "Step 3: Replace duplicated code with calls to the extracted code"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_information_expert(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Information Expert Principle
            Assign responsibility to the class that has the information needed to fulfill it. A method should be on the object whose data it primarily uses.

            ### Signs of Information Expert Violation (Feature Envy):
            - Methods that manipulate another object's data more than their own
            - Heavy use of external object getters/setters
            - Methods that would be simpler if moved to another class
            - "Get" data, manipulate, "Set" data pattern

            ### Common Examples:
            - Invoice class calculating Customer's discount
            - Order class determining Shipping cost based on Address attributes
            - Report class processing and formatting User profile data

            ## Violation Analysis
            Analyze the following code for Information Expert violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential Information Expert concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the Information Expert concern (feature envy)",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Move the method to the class whose data it primarily uses",
                "Step 2: Update calling code to use the new location",
                "Step 3: Consider if behavior belongs with data (information expert)"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_encapsulation(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Encapsulation
            Hide internal state and require all interaction to be performed through an object's methods. Access to internal state should be controlled.

            ### Signs of Encapsulation Violation:
            - Excessive use of attr_accessor (many public read/write attributes)
            - Direct manipulation of instance variables from outside
            - High ratio of public methods to total methods
            - Methods that expose internal representation

            ### Common Examples:
            - Class with 10+ attr_accessors exposing all internals
            - Public methods that return internal collections directly
            - Allowing direct modification of critical state

            ## Violation Analysis
            Analyze the following code for Encapsulation violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential Encapsulation concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the Encapsulation concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Replace attr_accessor with attr_reader for read-only access",
                "Step 2: Add specific methods to modify state with validation",
                "Step 3: Return copies of internal collections, not the originals"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        def self.prompt_for_overuse_class_methods(context)
          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## Overuse of Class Methods
            Object-oriented design favors instance methods over class methods. Class methods indicate procedural design and reduce testability and flexibility.

            ### Signs of Class Method Overuse:
            - High ratio of class methods to instance methods
            - Classes with mostly or only class methods
            - "Helper" or "Utility" classes with only class methods
            - Stateless classes that could be instance-based

            ### Common Examples:
            - Calculator.calculate(x, y) instead of calculator.calculate(x, y)
            - EmailService.send_email(to, subject, body) as class method
            - Validator.valid?(data) utility class with only class methods

            ## Violation Analysis
            Analyze the following code for Class Method Overuse:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential Class Method Overuse concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation of the class method overuse concern",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": [
                "Step 1: Convert class methods to instance methods",
                "Step 2: Initialize object with required dependencies",
                "Step 3: Update callers to instantiate and use instance methods"
              ],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        # ==========================================================================
        # Generic Fallback
        # ==========================================================================

        def self.generic_principle_prompt(principle, context)
          desc = principle_description(principle)

          <<~PROMPT
            You are an expert software design analyst specializing in Ruby and object-oriented design principles.

            ## #{desc[:name]}
            #{desc[:description]}

            ### Signs of Violation:
            #{desc[:signs].map { |s| "- #{s}" }.join("\n            ")}

            ### Common Examples:
            #{desc[:examples].map { |e| "- #{e}" }.join("\n            ")}

            ## Violation Analysis
            Analyze the following code for #{desc[:name]} violations:

            ```ruby
            #{context[:code] || context[:context] || '# Code not provided'}
            ```

            **Violation Details:**
            - Class: #{context[:class_name] || 'Unknown'}
            - Reason: #{context[:reason] || 'Potential concern'}
            - Line: #{context[:line] || 'N/A'}

            ## Required Response Format (JSON)
            Provide your analysis as a JSON object with these exact keys:
            {
              "success": true/false,
              "severity": "critical/high/medium/low",
              "explanation": "Clear explanation",
              "suggested_refactor": "Brief refactoring approach",
              "impact": ["First negative impact", "Second negative impact"],
              "refactoring_steps": ["Step 1", "Step 2", "Step 3"],
              "benefits": ["First benefit", "Second benefit"],
              "model": "gpt-4o-mini",
              "analyzed_at": "#{Time.now.iso8601}"
            }
          PROMPT
        end

        # ==========================================================================
        # Principle Descriptions
        # ==========================================================================

        def self.descriptions
          {
            srp: {
              name: 'Single Responsibility Principle (SRP)',
              description: 'A class should have one, and only one, reason to change.',
              signs: ['Many methods (>7-10)', 'Multiple distinct responsibilities', 'Generic class names'],
              examples: ['User handling auth, email, and logging', 'Order processing payment, email, and inventory']
            },
            ocp: {
              name: 'Open/Closed Principle (OCP)',
              description: 'Software entities should be open for extension but closed for modification.',
              signs: ['Type-checking conditionals', 'Large if/elsif chains', 'Hard-coded class references'],
              examples: ['Payment processor with case on payment_type', 'Report generator with format checks']
            },
            lsp: {
              name: 'Liskov Substitution Principle (LSP)',
              description: 'Subtypes must be substitutable for their base types.',
              signs: ['Subclass throws unexpected exceptions', 'Different return types', 'Stricter preconditions'],
              examples: ['Penguin that cannot fly extending Bird', 'Square breaking Rectangle behavior']
            },
            isp: {
              name: 'Interface Segregation Principle (ISP)',
              description: 'Clients should not be forced to depend on methods they don\'t use.',
              signs: ['Fat interfaces with many methods', 'NotImplementedError in implementers'],
              examples: ['Worker with work(), eat(), sleep()', 'Printer with print(), scan(), fax()']
            },
            dip: {
              name: 'Dependency Inversion Principle (DIP)',
              description: 'Depend on abstractions, not concretions.',
              signs: ['Direct .new instantiation', 'Tight coupling to implementations'],
              examples: ['Controller creating Database directly', 'Service instantiating HTTP client']
            },
            law_of_demeter: {
              name: 'Law of Demeter',
              description: 'Don\'t talk to strangers. Only talk to immediate friends.',
              signs: ['Long method chains (a.b.c.d)', 'Deep object navigation'],
              examples: ['user.account.settings.theme', 'car.engine.piston.stroke_length']
            },
            dry: {
              name: 'Don\'t Repeat Yourself (DRY)',
              description: 'Each piece of knowledge must have a single representation.',
              signs: ['Similar code in multiple places', 'Duplicated logic', 'Copy-pasted code'],
              examples: ['Repeated validation code', 'Same query pattern in multiple places']
            },
            information_expert: {
              name: 'Information Expert Principle',
              description: 'Assign responsibility to the class that has the information needed.',
              signs: ['Feature envy - manipulating other objects\' data', 'Heavy use of external getters'],
              examples: ['Invoice calculating Customer discount', 'Order determining Shipping from Address']
            },
            encapsulation: {
              name: 'Encapsulation',
              description: 'Hide internal state and require interaction through methods.',
              signs: ['Many attr_accessors', 'Direct state manipulation', 'High public method ratio'],
              examples: ['Class exposing all internals', 'Returning internal collections directly']
            },
            overuse_class_methods: {
              name: 'Overuse of Class Methods',
              description: 'Object-oriented design favors instance methods over class methods.',
              signs: ['High class:instance method ratio', 'Stateless utility classes'],
              examples: ['Calculator.calculate as class method', 'Validator utility class']
            }
          }
        end

        def self.generic_description(principle)
          name = principle.to_s.upcase.gsub('_', ' ')
          {
            name: name,
            description: "#{name} - Design principle to follow.",
            signs: ['Violation detected'],
            examples: ['Example needed']
          }
        end
      end
    end
  end
end
